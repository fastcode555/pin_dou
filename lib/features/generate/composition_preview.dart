import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../core/boards/board_layout.dart';
import '../../core/imaging/compose.dart';
import '../../res/candy_theme.dart';
import '../../res/colours.dart';

/// The board array with the image placed per [composition]. One finger pans,
/// two fingers (or the mouse wheel) zoom; every change is reported through [onChanged].
class CompositionPreview extends StatefulWidget {
  final ui.Image? image;
  final int srcW;
  final int srcH;
  final BoardLayout layout;
  final Composition composition;
  final ValueChanged<Composition> onChanged;
  final double maxHeight;

  const CompositionPreview({
    super.key,
    required this.image,
    required this.srcW,
    required this.srcH,
    required this.layout,
    required this.composition,
    required this.onChanged,
    this.maxHeight = 300,
  });

  @override
  State<CompositionPreview> createState() => _CompositionPreviewState();
}

class _CompositionPreviewState extends State<CompositionPreview> {
  /// Composition during a gesture: several pointer events can arrive before the
  /// parent rebuilds with the value reported last.
  Composition? _live;
  double _startZoom = 1;

  @override
  Widget build(BuildContext context) {
    final gw = widget.layout.gridWidth, gh = widget.layout.gridHeight;
    return LayoutBuilder(builder: (context, constraints) {
      var w = constraints.maxWidth;
      var h = w * gh / gw;
      if (h > widget.maxHeight) {
        h = widget.maxHeight;
        w = h * gw / gh;
      }
      final cellPx = w / gw;
      return container.center.child(Listener(
        onPointerSignal: (e) {
          if (e is! PointerScrollEvent) return;
          GestureBinding.instance.pointerSignalResolver.register(e, (event) {
            final dy = (event as PointerScrollEvent).scrollDelta.dy;
            if (dy != 0) widget.onChanged(zoomComposition(widget.composition, math.exp(-dy / 300)));
          });
        },
        child: GestureDetector(
        onScaleStart: (_) {
          _live = widget.composition;
          _startZoom = widget.composition.zoom;
        },
        onScaleUpdate: (d) {
          var c = _live ?? widget.composition;
          if (d.pointerCount > 1) c = zoomComposition(c.copyWith(zoom: _startZoom), d.scale);
          c = panComposition(c,
              srcW: widget.srcW,
              srcH: widget.srcH,
              outW: gw,
              outH: gh,
              dx: d.focalPointDelta.dx / cellPx,
              dy: d.focalPointDelta.dy / cellPx);
          _live = c;
          widget.onChanged(c);
        },
        onScaleEnd: (_) => _live = null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(cardRadius),
          child: CustomPaint(
            size: Size(w, h),
            painter: _PreviewPainter(
              image: widget.image,
              srcW: widget.srcW,
              srcH: widget.srcH,
              layout: widget.layout,
              composition: widget.composition,
              labelStyle: ts.f11.white.mk,
            ),
          ),
        ),
      )));
    });
  }
}

class _PreviewPainter extends CustomPainter {
  final ui.Image? image;
  final int srcW;
  final int srcH;
  final BoardLayout layout;
  final Composition composition;
  final TextStyle labelStyle;

  _PreviewPainter({
    required this.image,
    required this.srcW,
    required this.srcH,
    required this.layout,
    required this.composition,
    required this.labelStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gw = layout.gridWidth, gh = layout.gridHeight, pegs = layout.type.pegs;
    final cell = size.width / gw;
    final frame = Offset.zero & size;
    canvas.save();
    canvas.clipRect(frame);
    canvas.drawRect(frame, Paint()..color = Colours.divider);

    final img = image;
    if (img != null) {
      final r = composeRect(srcW, srcH, composition, gw, gh);
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromLTWH(r.left * cell, r.top * cell, r.width * cell, r.height * cell),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }

    final line = Paint()
      ..color = Colours.brand
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (var x = 0; x <= gw; x += pegs) {
      final px = math.min(x * cell, size.width - 0.75);
      canvas.drawLine(Offset(px, 0), Offset(px, size.height), line);
    }
    for (var y = 0; y <= gh; y += pegs) {
      final py = math.min(y * cell, size.height - 0.75);
      canvas.drawLine(Offset(0, py), Offset(size.width, py), line);
    }

    final labelBg = Paint()..color = Colours.ink.withValues(alpha: 0.55);
    for (var row = 0; row < layout.rows; row++) {
      for (var col = 0; col < layout.cols; col++) {
        final tp = TextPainter(
          text: TextSpan(text: boardId(row, col), style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final origin = Offset(col * pegs * cell + 4, row * pegs * cell + 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(origin.dx, origin.dy, tp.width + 8, tp.height + 2), const Radius.circular(4)),
          labelBg,
        );
        tp.paint(canvas, origin + const Offset(4, 1));
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PreviewPainter old) =>
      old.image != image ||
      old.composition != composition ||
      old.layout.type != layout.type ||
      old.layout.cols != layout.cols ||
      old.layout.rows != layout.rows ||
      old.srcW != srcW ||
      old.srcH != srcH;
}
