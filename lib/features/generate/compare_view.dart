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

  /// One pixel per cell, [gridW] × [gridH].
  final ui.Image? pattern;
  final int gridW;
  final int gridH;
  final double maxHeight;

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
  });

  @override
  State<CompareView> createState() => _CompareViewState();
}

class _CompareViewState extends State<CompareView> {
  double _split = 0.5;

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
          child: CustomPaint(
            size: Size(w, h),
            painter: _ComparePainter(
              original: widget.original,
              srcW: widget.srcW,
              srcH: widget.srcH,
              composition: widget.composition,
              pattern: widget.pattern,
              gridW: widget.gridW,
              gridH: widget.gridH,
              split: _split,
              labelStyle: ts.f11.white.mk,
            ),
          ),
        ));
      });
}

class _ComparePainter extends CustomPainter {
  final ui.Image? original;
  final int srcW;
  final int srcH;
  final Composition composition;
  final ui.Image? pattern;
  final int gridW;
  final int gridH;
  final double split;
  final TextStyle labelStyle;

  _ComparePainter({
    required this.original,
    required this.srcW,
    required this.srcH,
    required this.composition,
    required this.pattern,
    required this.gridW,
    required this.gridH,
    required this.split,
    required this.labelStyle,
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
      canvas.drawImageRect(
        pat,
        Rect.fromLTWH(0, 0, pat.width.toDouble(), pat.height.toDouble()),
        frame,
        Paint()..filterQuality = FilterQuality.none,
      );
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
      old.composition != composition ||
      old.split != split ||
      old.gridW != gridW ||
      old.gridH != gridH ||
      old.srcW != srcW ||
      old.srcH != srcH;
}
