import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../common/candy/candy_button.dart';
import '../common/adaptive.dart';
import '../../core/imaging/background.dart';
import '../../core/imaging/raster.dart';
import '../../platform/subject_segmenter.dart';
import '../../res/tailwind_ext.dart';
import '../common/image_codec.dart';
import '../create/discard_dialog.dart';
import '../create/draft.dart';
import '../create/no_draft_view.dart';

enum _Tool { move, erase, restore, wand }

/// F2 (spec 4, 6.1): optional background removal between import and size. Every tool edits
/// one alpha mask over the imported picture: the subject found automatically (Vision on
/// iOS 17+, the bundled U²-Net-P on Android), solid-color removal from the border, a magic
/// wand, and erase/restore brushes. Going on bakes the mask into the draft's picture.
class BackgroundPage extends ConsumerStatefulWidget {
  const BackgroundPage({super.key});

  @override
  ConsumerState<BackgroundPage> createState() => _BackgroundPageState();
}

class _BackgroundPageState extends ConsumerState<BackgroundPage> {
  static const _maxUndo = 10;

  /// Less than this share of the picture left is "everything erased".
  static const _minKept = 0.005;

  /// The picture and its PNG as imported: masks always apply to these, so restoring
  /// brings back what was erased, also after the draft took an earlier result.
  RgbaImage? _original;
  late Uint8List _originalPng;
  late Uint8List _mask;

  /// The mask whose result the draft holds now.
  late Uint8List _applied;
  final _undo = <Uint8List>[];

  ui.Image? _preview, _source;
  int _previewGen = 0;

  _Tool _tool = _Tool.move;
  double _brush = 24;

  /// 10 ≈ RGB distance 44: room for JPEG noise in a flat background, but light skin, pastels and light grey
  /// (66–78 from white) stay when they sit on white. 20 took them all.
  int _tolerance = 10;
  bool _busy = false;
  bool? _canAuto;
  final _view = TransformationController();

  /// The stroke under the finger and the finished ones the preview does not show yet.
  _Stroke? _live;
  final _committed = <_Stroke>[];
  final _strokeTick = ValueNotifier(0);
  int? _pointer;
  Offset? _downAt;

  /// Fingers on the canvas. A second one makes the gesture a pinch: the stroke or tap of the first is dropped.
  final _fingers = <int>{};

  /// Keeps the page drawn while it pops after the draft was cleared.
  Draft? _lastDraft;
  bool _leaving = false;

  @override
  void dispose() {
    _view.dispose();
    _strokeTick.dispose();
    _preview?.dispose();
    _source?.dispose();
    super.dispose();
  }

  void _start(Draft d) {
    final img = _original = d.source;
    _originalPng = d.sourcePng;
    _mask = _applied = fullMask(img.width, img.height);
    _render();
    rgbaToUiImage(img).then((i) {
      if (!mounted) return i.dispose();
      setState(() => _source = i);
    });
    ref.read(subjectSegmenterProvider).available().then((ok) {
      if (mounted) setState(() => _canAuto = ok);
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(draftProvider) ?? _lastDraft;
    if (d == null) return const NoDraftView();
    _lastDraft = d;
    if (_original == null) _start(d);
    final img = _original!;
    final brush = _tool == _Tool.erase || _tool == _Tool.restore;

    return PopScope(
      // This is the first step after import: leaving drops the new work, so ask first.
      canPop: !d.dirty || _leaving,
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop, d),
      child: Scaffold(
        key: const Key('page-background'),
        appBar: AppBar(
          title: '去背景'.text.f18.bold.mk,
          actions: [
            TextButton(
              key: const Key('bg-skip'),
              onPressed: _busy ? null : () => Debouncer.instance.doubleClickCheck(_skip),
              child: '跳过'.text.mk,
            ),
          ],
        ),
        body: column.crossStretch.children([
          container.expanded.ph16.pt12.pb8.child(_canvas(img)),
          _busy ? container.h4.child(const LinearProgressIndicator()) : container.h4.mk,
          container.ph16.pt8.child(wrap.spacing8.runSpacing4.children([
            _toolChip(_Tool.move, 'tool-move', '移动', Icons.open_with),
            _toolChip(_Tool.erase, 'tool-erase', '擦除', Icons.cleaning_services_outlined),
            _toolChip(_Tool.restore, 'tool-restore', '恢复', Icons.brush_outlined),
            _toolChip(_Tool.wand, 'tool-wand', '魔棒', Icons.auto_fix_high_outlined),
          ])),
          container.ph16.child(row.children([
            container.w64.child((brush ? '画笔 ${_brush.round()}' : '容差 $_tolerance').text.inkSub.f13.mk),
            container.expanded.child(brush
                ? Slider(
                    key: const Key('bg-brush'),
                    min: 8,
                    max: 80,
                    value: _brush,
                    onChanged: _busy ? null : (v) => setState(() => _brush = v),
                  )
                : Slider(
                    key: const Key('bg-tolerance'),
                    max: 100,
                    divisions: 100,
                    value: _tolerance.toDouble(),
                    onChanged: _busy ? null : (v) => setState(() => _tolerance = v.round()),
                  )),
          ])),
          container.ph16.child(wrap.spacing8.runSpacing4.children([
            _action('bg-auto', Icons.auto_awesome_outlined, '自动抠图', _canAuto == true ? _auto : null),
            _action('bg-solid', Icons.format_color_reset_outlined, '去纯色背景', _solid),
            _action('bg-undo', Icons.undo, '撤销', _undo.isEmpty ? null : _undoLast),
            _action('bg-reset', Icons.restart_alt, '重来', _reset),
          ])),
          if (_canAuto == false)
            container.ph16.pt4.child('这台设备不支持自动抠图，可以用去纯色背景和橡皮'.text.inkSub.f12.mk),
        ]),
        bottomNavigationBar: SafeArea(
          child: container.ph(barInset(context)).pv8.child(
            CandyButton(
              key: const Key('bg-next'),
              expand: true,
              onPressed: _busy ? null : () => Debouncer.instance.doubleClickCheck(_next),
              child: '下一步'.text.mk,
            ),
          ),
        ),
      ),
    );
  }

  Widget _toolChip(_Tool tool, String key, String label, IconData icon) => ChoiceChip(
        key: Key(key),
        avatar: icon.icon.s18.mk,
        label: label.text.mk,
        selected: _tool == tool,
        showCheckmark: false,
        onSelected: _busy ? null : (_) => setState(() => _tool = tool),
      );

  Widget _action(String key, IconData icon, String label, void Function()? onPressed) => OutlinedButton.icon(
        key: Key(key),
        onPressed: _busy ? null : onPressed,
        icon: icon.icon.s18.mk,
        label: label.text.mk,
      );

  /// The picture fitted in the free space on a checkerboard. Two fingers zoom with every tool;
  /// one finger pans in 移动 mode and draws or taps with the others.
  Widget _canvas(RgbaImage img) => LayoutBuilder(builder: (context, box) {
        final fit = math.min(box.maxWidth / img.width, box.maxHeight / img.height);
        // Counts fingers anywhere on the canvas, also off the picture, where the drawing listener does not hear them.
        return Listener(
          onPointerDown: _fingerDown,
          onPointerUp: (e) => _fingers.remove(e.pointer),
          onPointerCancel: (e) => _fingers.remove(e.pointer),
          child: InteractiveViewer(
            key: const Key('bg-canvas'),
            transformationController: _view,
            maxScale: 8,
            panEnabled: _tool == _Tool.move && !_busy,
            scaleEnabled: !_busy,
            child: container.center.child(Listener(
              onPointerDown: (e) => _down(e, fit),
              onPointerMove: (e) => _move(e, fit),
              onPointerUp: (e) => _up(e, fit),
              onPointerCancel: _cancel,
              child: CustomPaint(
                key: const Key('bg-image'),
                size: Size(img.width * fit, img.height * fit),
                painter: _CanvasPainter(
                  preview: _preview,
                  source: _source,
                  imageWidth: img.width,
                  strokes: [..._committed, if (_live != null) _live!],
                  repaint: _strokeTick,
                ),
              ),
            )),
          ),
        );
      });

  /// Brush radius in image pixels: the slider is in screen pixels at the current zoom.
  double _radius(double fit) => _brush / 2 / (fit * _view.value.getMaxScaleOnAxis());

  /// Runs after the drawing listener for the same event, so [_down] never sees its own finger in [_fingers].
  void _fingerDown(PointerDownEvent e) {
    _fingers.add(e.pointer);
    if (_fingers.length < 2 || _pointer == null) return;
    setState(() {
      _pointer = null;
      _live = null;
    });
  }

  void _down(PointerDownEvent e, double fit) {
    if (_busy || _tool == _Tool.move || _fingers.isNotEmpty) return;
    _pointer = e.pointer;
    _downAt = e.localPosition;
    if (_tool == _Tool.wand) return;
    setState(() => _live = _Stroke([e.localPosition / fit], erase: _tool == _Tool.erase, radius: _radius(fit)));
  }

  void _move(PointerMoveEvent e, double fit) {
    if (e.pointer != _pointer || _live == null) return;
    _live!.points.add(e.localPosition / fit);
    _strokeTick.value++;
  }

  void _up(PointerUpEvent e, double fit) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    final stroke = _live;
    _live = null;
    // A stroke finishes even if the tool changed meanwhile; without one, a short press is a wand tap.
    if (stroke == null) {
      if (_tool == _Tool.wand && (e.localPosition - _downAt!).distance < kTouchSlop) _wand(e.localPosition / fit);
      return;
    }
    final img = _original!;
    final points = [for (final p in stroke.points) (p.dx, p.dy)];
    _committed.add(stroke);
    _setMask(brushMask(_mask, img.width, img.height, points, stroke.radius, erase: stroke.erase));
  }

  void _cancel(PointerCancelEvent e) {
    if (e.pointer != _pointer) return;
    setState(() {
      _pointer = null;
      _live = null;
    });
  }

  /// Makes [next] the mask (undoable) and redraws; a mask that changes nothing is dropped.
  void _setMask(Uint8List next) {
    if (listEquals(next, _mask)) {
      if (_committed.isNotEmpty) setState(_committed.clear);
      return;
    }
    _undo.add(_mask);
    if (_undo.length > _maxUndo) _undo.removeAt(0);
    setState(() => _mask = next);
    _render();
  }

  void _undoLast() {
    if (_undo.isEmpty) return;
    setState(() => _mask = _undo.removeLast());
    _render();
  }

  void _reset() {
    final img = _original!;
    _setMask(fullMask(img.width, img.height));
    _view.value = Matrix4.identity();
  }

  /// Rebuilds the preview from the mask; only the latest request lands.
  Future<void> _render() async {
    final gen = ++_previewGen;
    final img = await rgbaToUiImage(applyAlphaMask(_original!, _mask));
    if (!mounted || gen != _previewGen) return img.dispose();
    setState(() {
      _preview?.dispose();
      _preview = img;
      _committed.clear();
    });
  }

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) _say('处理失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: message.text.mk));

  // Fills run in an isolate; static, so the closure holds the arguments and nothing of the page.
  static Future<Uint8List> _solidIn(RgbaImage img, Uint8List mask, int tolerance) =>
      Isolate.run(() => removeSolidBackground(img, mask, tolerance: tolerance));

  static Future<Uint8List> _wandIn(RgbaImage img, Uint8List mask, int x, int y, int tolerance) =>
      Isolate.run(() => removeRegionAt(img, mask, x, y, tolerance: tolerance));

  Future<void> _solid() => _run(() async {
        final next = await _solidIn(_original!, _mask, _tolerance);
        if (mounted) _setMask(next);
      });

  Future<void> _wand(Offset at) => _run(() async {
        final next = await _wandIn(_original!, _mask, at.dx.floor(), at.dy.floor(), _tolerance);
        if (mounted) _setMask(next);
      });

  Future<void> _auto() => _run(() async {
        final Uint8List? found;
        try {
          found = await ref.read(subjectSegmenterProvider).foregroundMask(_original!);
        } catch (_) {
          if (mounted) _say('自动抠图失败，可以用去纯色背景和橡皮');
          return;
        }
        if (!mounted) return;
        if (found == null || keptFraction(found) < _minKept) return _say('没找到明显的主体，可以试试去纯色背景');
        _setMask(found);
      });

  /// Puts the mask's result into the draft (unless it is there already) and goes on.
  Future<void> _next() => _run(() async {
        final mask = _mask;
        if (keptFraction(mask) < _minKept) return _say('几乎全擦掉了，至少留下一部分');
        if (!identical(mask, _applied)) {
          final notifier = ref.read(draftProvider.notifier);
          if (mask.every((v) => v == 255)) {
            notifier.setSource(_original!, _originalPng);
          } else {
            final masked = applyAlphaMask(_original!, mask);
            final png = await encodePng(masked);
            if (!mounted) return;
            notifier.setSource(masked, png);
          }
          _applied = mask;
        }
        if (mounted) context.push('/create/size?from=background');
      });

  /// Goes on with the picture as imported; the edits stay here for coming back.
  void _skip() {
    if (!_applied.every((v) => v == 255)) {
      ref.read(draftProvider.notifier).setSource(_original!, _originalPng);
      _applied = fullMask(_original!.width, _original!.height);
    }
    context.push('/create/size?from=background');
  }

  Future<void> _onPop(bool didPop, Draft d) async {
    if (didPop) return;
    final discard = await confirmDiscard(context, isNew: d.projectId == null);
    if (!discard || !mounted) return;
    _leaving = true;
    Navigator.of(context).pop();
    ref.read(draftProvider.notifier).clear();
  }
}

/// A brush stroke in image pixels.
class _Stroke {
  final List<Offset> points;
  final bool erase;
  final double radius;

  _Stroke(this.points, {required this.erase, required this.radius});
}

class _CanvasPainter extends CustomPainter {
  final ui.Image? preview, source;
  final int imageWidth;
  final List<_Stroke> strokes;

  _CanvasPainter({
    required this.preview,
    required this.source,
    required this.imageWidth,
    required this.strokes,
    required Listenable repaint,
  }) : super(repaint: repaint);

  static const _cell = 10.0;
  static const _light = Color(0xFFFFFFFF), _dark = Color(0xFFE3E3E3);

  @override
  void paint(Canvas canvas, Size size) {
    final dst = Offset.zero & size;
    canvas.drawRect(dst, Paint()..color = _light);
    final squares = Path();
    for (var y = 0.0; y < size.height; y += _cell) {
      for (var x = (y / _cell).round().isOdd ? _cell : 0.0; x < size.width; x += 2 * _cell) {
        squares.addRect(Rect.fromLTWH(x, y, math.min(_cell, size.width - x), math.min(_cell, size.height - y)));
      }
    }
    canvas.drawPath(squares, Paint()..color = _dark);

    final p = preview;
    if (p == null) return;
    final scale = size.width / imageWidth;
    final src = Offset.zero & Size(p.width.toDouble(), p.height.toDouble());
    final image = Paint()..filterQuality = FilterQuality.medium;
    canvas.saveLayer(dst, Paint());
    canvas.drawImageRect(p, src, dst, image);
    for (final s in strokes) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = s.radius * 2 * scale;
      final path = Path()..moveTo(s.points.first.dx * scale, s.points.first.dy * scale);
      for (final q in s.points.skip(1)) {
        path.lineTo(q.dx * scale, q.dy * scale);
      }
      // A dot still needs a segment for the round cap to draw it.
      if (s.points.length == 1) path.relativeLineTo(0.01, 0);
      if (s.erase) {
        canvas.drawPath(path, line..blendMode = BlendMode.clear);
      } else if (source != null) {
        canvas.saveLayer(dst, Paint());
        canvas.drawPath(path, line..color = const Color(0xFF000000));
        canvas.drawImageRect(source!, src, dst, Paint()
          ..filterQuality = FilterQuality.medium
          ..blendMode = BlendMode.srcIn);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CanvasPainter old) => true;
}
