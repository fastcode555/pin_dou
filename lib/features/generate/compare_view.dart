import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../core/imaging/compose.dart';
import '../../res/colours.dart';

/// The composed original (left of the divider) against the bead pattern
/// (right), cell for cell. Drag or tap anywhere to move the divider.
class CompareView extends StatefulWidget {
  final ui.Image? original;
  final int srcW;
  final int srcH;
  final Composition composition;

  /// The pattern drawn as beads, [gridW] × [gridH] cells of equal size.
  final ui.Image? pattern;
  final int gridW;
  final int gridH;
  final double maxHeight;

  /// How a newly arrived [pattern] appears: rows popping out from the top
  /// (600 ms) when true, a 150 ms fade over the previous pattern when false;
  /// at once when animations are disabled. The view keeps its own handles, so
  /// the caller may dispose a pattern as soon as it hands over a new one.
  final bool reveal;

  const CompareView({
    super.key,
    required this.original,
    required this.srcW,
    required this.srcH,
    required this.composition,
    required this.pattern,
    required this.gridW,
    required this.gridH,
    this.maxHeight = 320,
    this.reveal = false,
  });

  @override
  State<CompareView> createState() => _CompareViewState();
}

class _CompareViewState extends State<CompareView> with SingleTickerProviderStateMixin {
  static const _revealTime = Duration(milliseconds: 600);
  static const _fadeTime = Duration(milliseconds: 150);

  double _split = 0.5;

  /// 0..1 through the current entrance; 1 when nothing is running.
  late final AnimationController _entrance = AnimationController(vsync: this, value: 1)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _dropPrevious();
    });
  bool _revealing = false;

  /// Our own handles on the pattern shown and, while it fades in, the one before it.
  ui.Image? _current;
  ui.Image? _previous;

  @override
  void initState() {
    super.initState();
    _current = widget.pattern?.clone();
  }

  void _dropPrevious() {
    _previous?.dispose();
    _previous = null;
  }

  @override
  void didUpdateWidget(CompareView old) {
    super.didUpdateWidget(old);
    if (widget.pattern == old.pattern) return;
    _dropPrevious();
    final arrived = widget.pattern?.clone();
    if (arrived == null || MediaQuery.disableAnimationsOf(context)) {
      _current?.dispose();
      _current = arrived;
      _entrance.value = 1;
      return;
    }
    _revealing = widget.reveal;
    if (_revealing) {
      _current?.dispose();
    } else {
      _previous = _current;
    }
    _current = arrived;
    _entrance.duration = _revealing ? _revealTime : _fadeTime;
    _entrance.forward(from: 0);
  }

  @override
  void dispose() {
    _entrance.dispose();
    _dropPrevious();
    _current?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        var w = constraints.maxWidth;
        var h = w * widget.gridH / widget.gridW;
        if (h > widget.maxHeight) {
          h = widget.maxHeight;
          w = h * widget.gridW / widget.gridH;
        }
        void moveTo(Offset p) => setState(() => _split = (p.dx / w).clamp(0.0, 1.0));
        return container.center.child(GestureDetector(
          key: const Key('compare-handle'),
          onHorizontalDragStart: (d) => moveTo(d.localPosition),
          onHorizontalDragUpdate: (d) => moveTo(d.localPosition),
          onTapUp: (d) => moveTo(d.localPosition),
          child: AnimatedBuilder(
            animation: _entrance,
            builder: (context, _) => CustomPaint(
            size: Size(w, h),
            painter: _ComparePainter(
              original: widget.original,
              srcW: widget.srcW,
              srcH: widget.srcH,
              composition: widget.composition,
              pattern: _current,
              previous: _previous,
              gridW: widget.gridW,
              gridH: widget.gridH,
              split: _split,
              labelStyle: ts.f11.white.mk,
              entrance: _entrance.value,
              revealing: _revealing,
            ),
          )),
        ));
      });
}

class _ComparePainter extends CustomPainter {
  final ui.Image? original;
  final int srcW;
  final int srcH;
  final Composition composition;
  final ui.Image? pattern;

  /// Drawn under [pattern] while it fades in.
  final ui.Image? previous;
  final int gridW;
  final int gridH;
  final double split;
  final TextStyle labelStyle;

  /// 0..1 through the pattern's entrance: rows popping out when [revealing], else a fade.
  final double entrance;
  final bool revealing;

  _ComparePainter({
    required this.original,
    required this.srcW,
    required this.srcH,
    required this.composition,
    required this.pattern,
    required this.previous,
    required this.gridW,
    required this.gridH,
    required this.split,
    required this.labelStyle,
    required this.entrance,
    required this.revealing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    final cell = size.width / gridW;
    final x = split * size.width;
    canvas.save();
    canvas.clipRect(frame);
    canvas.drawRect(frame, Paint()..color = Colours.divider);

    final src = original;
    if (src != null) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, 0, x, size.height));
      final r = composeRect(srcW, srcH, composition, gridW, gridH);
      canvas.drawImageRect(
        src,
        Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
        Rect.fromLTWH(r.left * cell, r.top * cell, r.width * cell, r.height * cell),
        Paint()..filterQuality = FilterQuality.medium,
      );
      canvas.restore();
    }

    final pat = pattern;
    if (pat != null) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(x, 0, size.width, size.height));
      _paintPattern(canvas, pat, frame);
      canvas.restore();
    }

    final knob = Offset(x, size.height / 2);
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()
      ..color = Colors.white
      ..strokeWidth = 2);
    canvas.drawCircle(knob, 13, Paint()..color = Colors.white);
    canvas.drawCircle(knob, 13, Paint()
      ..color = Colours.ink.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke);
    final arrow = Paint()
      ..color = Colours.ink
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
        Path()
          ..moveTo(knob.dx - 3, knob.dy - 5)
          ..lineTo(knob.dx - 8, knob.dy)
          ..lineTo(knob.dx - 3, knob.dy + 5)
          ..moveTo(knob.dx + 3, knob.dy - 5)
          ..lineTo(knob.dx + 8, knob.dy)
          ..lineTo(knob.dx + 3, knob.dy + 5),
        arrow);

    _label(canvas, '原图', size, alignRight: false);
    _label(canvas, '图纸', size, alignRight: true);
    canvas.restore();
  }

  /// Rows (in groups of 8 above 120 rows) start one after another and each
  /// grows from its middle line to full height, so the pattern rolls out
  /// from the top.
  void _paintPattern(Canvas canvas, ui.Image pat, Rect frame) {
    final paint = Paint()..filterQuality = FilterQuality.medium;
    final whole = Rect.fromLTWH(0, 0, pat.width.toDouble(), pat.height.toDouble());
    if (entrance >= 1) {
      canvas.drawImageRect(pat, whole, frame, paint);
      return;
    }
    if (!revealing) {
      final prev = previous;
      if (prev != null) {
        canvas.drawImageRect(prev, Rect.fromLTWH(0, 0, prev.width.toDouble(), prev.height.toDouble()), frame, paint);
      }
      canvas.drawImageRect(pat, whole, frame, paint..color = Color.fromRGBO(0, 0, 0, entrance));
      return;
    }
    final per = gridH > 120 ? 8 : 1;
    final units = (gridH / per).ceil();
    // Each unit takes the last 30 % of its own window; starts are spread over the first 70 %.
    const span = 0.3;
    for (var i = 0; i < units; i++) {
      final start = units == 1 ? 0.0 : i / (units - 1) * (1 - span);
      final local = ((entrance - start) / span).clamp(0.0, 1.0);
      if (local <= 0) break;
      final scale = Curves.easeOutBack.transform(local);
      final r0 = i * per, r1 = (r0 + per).clamp(0, gridH);
      final src = Rect.fromLTRB(0, whole.height * r0 / gridH, whole.width, whole.height * r1 / gridH);
      final top = frame.height * r0 / gridH, bottom = frame.height * r1 / gridH;
      final mid = (top + bottom) / 2, half = (bottom - top) / 2 * scale;
      canvas.drawImageRect(pat, src, Rect.fromLTRB(frame.left, mid - half, frame.right, mid + half), paint);
    }
  }

  void _label(Canvas canvas, String text, Size size, {required bool alignRight}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = tp.width + 10, h = tp.height + 4;
    final left = alignRight ? size.width - w - 6 : 6.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(left, 6, w, h), const Radius.circular(4)),
      Paint()..color = Colours.ink.withValues(alpha: 0.55),
    );
    tp.paint(canvas, Offset(left + 5, 8));
    tp.dispose();
  }

  @override
  bool shouldRepaint(_ComparePainter old) =>
      old.original != original ||
      old.pattern != pattern ||
      old.previous != previous ||
      old.composition != composition ||
      old.split != split ||
      old.entrance != entrance ||
      old.revealing != revealing ||
      old.gridW != gridW ||
      old.gridH != gridH ||
      old.srcW != srcW ||
      old.srcH != srcH;
}
