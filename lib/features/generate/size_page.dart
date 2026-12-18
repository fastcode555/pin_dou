import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/boards/board_layout.dart';
import '../../core/boards/sizing.dart';
import '../../core/imaging/compose.dart';
import '../../core/imaging/raster.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/format.dart';
import '../common/image_codec.dart';
import '../create/draft.dart';
import '../create/discard_dialog.dart';
import '../create/no_draft_view.dart';
import 'composition_preview.dart';

/// F3: board type and count (by boards or by finished width) plus composition.
class SizePage extends ConsumerStatefulWidget {
  /// 'generate' when opened from the generate page, which it then returns to;
  /// 'background' when opened from background removal, which back returns to without asking.
  final String? from;

  const SizePage({super.key, this.from});

  @override
  ConsumerState<SizePage> createState() => _SizePageState();
}

class _SizePageState extends ConsumerState<SizePage> {
  final _width = TextEditingController();
  bool _byWidth = false;
  String? _widthError;
  String? _limitNote;

  /// Last finished width applied; board counts follow it until set by hand.
  double? _appliedWidthCm;
  RgbaImage? _imageFor;
  ui.Image? _image;

  /// Keeps the page drawn while it pops after the draft was cleared.
  Draft? _lastDraft;
  bool _leaving = false;

  bool get _fromGenerate => widget.from == 'generate';

  @override
  void dispose() {
    _width.dispose();
    _image?.dispose();
    super.dispose();
  }

  void _ensureImage(RgbaImage source) {
    if (identical(source, _imageFor)) return;
    _imageFor = source;
    rgbaToUiImage(source).then((img) {
      if (!mounted || !identical(source, _imageFor)) {
        img.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = img;
      });
    });
  }

  void _applyWidth(Draft d, AppSettings s) {
    final v = double.tryParse(_width.text.trim());
    if (v == null || !(v > 0) || !v.isFinite) {
      setState(() {
        _widthError = '请输入大于 0 的宽度';
        _limitNote = null;
      });
      return;
    }
    _setWidth(v, d, s);
    // iOS decimal pads have no return key: put the keyboard away once applied.
    FocusManager.instance.primaryFocus?.unfocus();
  }

  /// Board counts reaching a finished width of [cm] on [d]'s board type,
  /// capped at the board limit (with a note saying so).
  void _setWidth(double cm, Draft d, AppSettings s) {
    final b = blocksForWidth(
      widthCm: cm,
      type: d.board,
      imageAspect: d.source.width / d.source.height,
      pitchMm: s.pitchMm,
      shrinkPct: s.shrinkPct,
    );
    final max = d.board.maxPerSide;
    final cols = math.min(b.cols, max), rows = math.min(b.rows, max);
    setState(() {
      _widthError = null;
      _appliedWidthCm = cm;
      _limitNote = (cols != b.cols || rows != b.rows) ? '已达上限 $cols×$rows 块' : null;
    });
    ref.read(draftProvider.notifier).setBlocks(cols, rows);
  }

  /// A new board type keeps the applied width, if any, rather than the counts.
  void _setBoard(BoardType type, AppSettings s) {
    ref.read(draftProvider.notifier).setBoard(type);
    final d = ref.read(draftProvider), w = _appliedWidthCm;
    if (d != null && w != null) {
      _setWidth(w, d, s);
    } else {
      setState(() => _limitNote = null);
    }
  }

  /// Counts set by hand no longer follow a width.
  void _setBlocks(int cols, int rows) {
    setState(() {
      _limitNote = null;
      _appliedWidthCm = null;
    });
    ref.read(draftProvider.notifier).setBlocks(cols, rows);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(draftProvider) ?? _lastDraft;
    if (d == null) return const NoDraftView();
    _lastDraft = d;
    _ensureImage(d.source);
    final s = ref.watch(settingsProvider).valueOrNull ?? AppSettings.defaults;
    final notifier = ref.read(draftProvider.notifier);
    final layout = d.layout;
    final gw = layout.gridWidth, gh = layout.gridHeight;
    final wCm = finishedSizeCm(gw, pitchMm: s.pitchMm, shrinkPct: s.shrinkPct);
    final hCm = finishedSizeCm(gh, pitchMm: s.pitchMm, shrinkPct: s.shrinkPct);
    final beads = estimateBeadCount(d.source, d.composition, gw, gh);

    return PopScope(
      // Going back to the import step leaves the flow: ask before dropping work. Background
      // removal is still part of it, so going back there keeps everything.
      canPop: _fromGenerate || widget.from == 'background' || !d.dirty || _leaving,
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop, d),
      child: Scaffold(
        appBar: AppBar(title: '尺寸与构图'.text.f18.medium.mk),
        // The preview shrinks with the space left (keyboard up, small phones) so the
        // controls below always keep room.
        body: LayoutBuilder(
            builder: (context, box) => column.crossStretch.children([
                  container.ph16.pt12.pb8.child(CompositionPreview(
                    key: const Key('composition-preview'),
                    image: _image,
                    srcW: d.source.width,
                    srcH: d.source.height,
                    layout: layout,
                    composition: d.composition,
                    onChanged: notifier.setComposition,
                    maxHeight: math.min(300, box.maxHeight * 0.45),
                  )),
                  container.ph16.child(
                    '拖动选取保留区域，双指缩放'.text.inkSub.f12.center.mk,
                  ),
                  container.expanded.child(SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    child: column.crossStart.p16.spacing12.children([
                      _StatsCard(gw: gw, gh: gh, wCm: wCm, hCm: hCm, beads: beads),
                      '板型'.text.inkSub.f13.mk,
                      SegmentedButton<BoardType>(
                        segments: [
                          for (final b in BoardType.values)
                            ButtonSegment(value: b, label: '${b.pegs} 钉'.text.mk),
                        ],
                        selected: {d.board},
                        showSelectedIcon: false,
                        onSelectionChanged: (v) => _setBoard(v.single, s),
                      ),
                      '方式'.text.inkSub.f13.mk,
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(value: false, label: '按板数'.text.mk),
                          ButtonSegment(value: true, label: '按宽度'.text.mk),
                        ],
                        selected: {_byWidth},
                        showSelectedIcon: false,
                        onSelectionChanged: (v) => setState(() => _byWidth = v.single),
                      ),
                      if (_byWidth) _widthRow(d, s) else _stepperRow(d),
                      if (_limitNote != null) _limitNote!.text.danger.f13.mk,
                      '构图'.text.inkSub.f13.mk,
                      SegmentedButton<FitMode>(
                        segments: [
                          ButtonSegment(value: FitMode.cover, label: '铺满'.text.mk),
                          ButtonSegment(value: FitMode.contain, label: '完整放入'.text.mk),
                        ],
                        selected: {d.composition.fit},
                        showSelectedIcon: false,
                        // Switching mode starts from a centred, unzoomed placement.
                        onSelectionChanged: (v) =>
                            notifier.setComposition(Composition(fit: v.single, align: d.composition.align)),
                      ),
                      _zoomRow(d),
                      if (d.composition.fit == FitMode.contain || d.composition.zoom < 1)
                        SegmentedButton<GridAlign>(
                          segments: [
                            ButtonSegment(value: GridAlign.center, label: '居中'.text.mk),
                            ButtonSegment(value: GridAlign.topLeft, label: '左上'.text.mk),
                          ],
                          selected: {d.composition.align},
                          showSelectedIcon: false,
                          onSelectionChanged: (v) =>
                              notifier.setComposition(d.composition.copyWith(align: v.single)),
                        ),
                    ]),
                  )),
                ])),
        bottomNavigationBar: SafeArea(
          child: container.ph16.pv8.child(
            FilledButton(
              onPressed: () => Debouncer.instance.doubleClickCheck(
                  () => _fromGenerate ? context.pop() : context.push('/create/generate?from=size')),
              child: '下一步'.text.mk,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onPop(bool didPop, Draft d) async {
    if (didPop) return;
    final discard = await confirmDiscard(context, isNew: d.projectId == null);
    if (!discard || !mounted) return;
    _leaving = true;
    Navigator.of(context).pop();
    ref.read(draftProvider.notifier).clear();
  }

  Widget _stepperRow(Draft d) {
    final max = d.board.maxPerSide;
    Widget stepper(String label, String key, int value, void Function(int) set) => row.spacing4.children([
          label.text.ink.f15.mk,
          IconButton(
            key: Key('$key-minus'),
            onPressed: value > 1 ? () => set(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          '$value'.text.ink.f16.medium.mk,
          IconButton(
            key: Key('$key-plus'),
            onPressed: value < max ? () => set(value + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ]);
    return row.spacing16.children([
      stepper('横', 'cols', d.cols, (v) => _setBlocks(v, d.rows)),
      stepper('竖', 'rows', d.rows, (v) => _setBlocks(d.cols, v)),
      '块'.text.inkSub.f14.mk,
    ]);
  }

  /// Pattern size 20–300 %: below 100 % the picture shrinks inside the board, so fewer beads.
  Widget _zoomRow(Draft d) {
    final c = d.composition, layout = d.layout;
    final pct = (c.zoom * 100).round().clamp(20, 300);
    final (pw, ph) = patternCells(d.source.width, d.source.height, c, layout.gridWidth, layout.gridHeight);
    return column.crossStretch.children([
      row.spaceBetween.children([
        '图案大小'.text.ink.f15.mk,
        '$pct%'.text.inkSub.f14.mk,
      ]),
      Slider(
        key: const Key('slider-zoom'),
        value: pct.toDouble(),
        min: 20,
        max: 300,
        divisions: 56,
        label: '$pct%',
        onChanged: (v) => ref.read(draftProvider.notifier).setComposition(c.copyWith(zoom: v / 100)),
      ),
      '图案 $pw × $ph 格'.text.inkSub.f13.mk,
    ]);
  }

  Widget _widthRow(Draft d, AppSettings s) => row.crossStart.spacing8.children([
        container.expanded.child(TextField(
          key: const Key('width-input'),
          controller: _width,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: '成品宽度',
            suffixText: 'cm',
            errorText: _widthError,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          // Touch taps outside do not unfocus by default on phones.
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          onSubmitted: (_) => _applyWidth(d, s),
        )),
        FilledButton(onPressed: () => _applyWidth(d, s), child: '应用'.text.mk),
      ]);
}

class _StatsCard extends StatelessWidget {
  final int gw;
  final int gh;
  final double wCm;
  final double hCm;
  final int beads;

  const _StatsCard(
      {required this.gw, required this.gh, required this.wCm, required this.hCm, required this.beads});

  @override
  Widget build(BuildContext context) => container.card.rounded12.p12.wInfinity.child(
        column.crossStart.spacing4.children([
          '$gw × $gh 格'.text.ink.f18.bold.mk,
          '成品约 ${wCm.toStringAsFixed(1)} × ${hCm.toStringAsFixed(1)} cm（含收缩）'.text.ink.f14.mk,
          '预计 ~${formatThousands(beads)} 颗'.text.ink.f14.mk,
          if (math.max(gw, gh) < 104) '照片建议 ≥ 104 格'.text.inkSub.f13.mk,
        ]),
      );
}
