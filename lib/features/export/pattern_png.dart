import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../../core/grid/grid_raster.dart';
import '../../res/colours.dart';
import '../common/image_codec.dart';

/// Longest side of an exported PNG, in pixels.
const int maxPngSide = 4096;

const int _titlePx = 48;
const _cellLine = Color(0xFFCCCCCC);
const _majorLine = Color(0xFF555555);

/// Pixels per cell for a PNG of the whole pattern: as large as fits in
/// [maxPngSide] with its margins and title bar, kept within 4..40.
int wholePatternCellPx(int columns, int rows) =>
    math.min(maxPngSide ~/ (columns + 2), (maxPngSide - _titlePx) ~/ (rows + 2)).clamp(4, 40);

/// PNG of the cells in [region] at [cellPx] pixels per cell (spec 8.2), on
/// white with a one-cell margin and, with [title], a 48 px title bar on top.
/// Codes are printed from 18 px per cell. [boardEvery] > 0 draws board lines
/// every that many cells; [mirrored] flips the region left to right.
Future<Uint8List> renderPatternPng({
  required BeadGrid grid,
  required Palette palette,
  required GridRect region,
  required int cellPx,
  bool mirrored = false,
  int boardEvery = 0,
  String? title,
}) async {
  final top = title == null ? 0 : _titlePx;
  final width = (region.width + 2) * cellPx, height = (region.height + 2) * cellPx + top;
  final cells = await rgbaToUiImage(regionToRaster(grid, palette, region, mirrored: mirrored));
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final left = cellPx.toDouble(), gridTop = (top + cellPx).toDouble();
  final gridWidth = (region.width * cellPx).toDouble(), gridHeight = (region.height * cellPx).toDouble();

  canvas.drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), Paint()..color = Colours.card);
  if (title != null) {
    final tp = TextPainter(
      text: TextSpan(text: title, style: const TextStyle(fontSize: 22, height: 1.2, color: Colours.ink)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(0, width - 2 * left));
    tp.paint(canvas, Offset(left, (_titlePx - tp.height) / 2));
    tp.dispose();
  }
  canvas.drawImageRect(
    cells,
    Rect.fromLTWH(0, 0, region.width.toDouble(), region.height.toDouble()),
    Rect.fromLTWH(left, gridTop, gridWidth, gridHeight),
    Paint()..filterQuality = FilterQuality.none,
  );

  if (cellPx >= 18) _paintCodes(canvas, grid, palette, region, cellPx, mirrored, Offset(left, gridTop));

  // Lines on cell boundaries, widest last: cells (from 8 px), every 13 cells,
  // boards, then the frame.
  void lines(int every, double lineWidth, Color color) {
    final paint = Paint()..color = color;
    final half = (lineWidth / 2).floorToDouble();
    for (var c = 0; c <= region.width; c += every) {
      canvas.drawRect(Rect.fromLTWH(left + c * cellPx - half, gridTop, lineWidth, gridHeight), paint);
    }
    for (var r = 0; r <= region.height; r += every) {
      canvas.drawRect(Rect.fromLTWH(left, gridTop + r * cellPx - half, gridWidth, lineWidth), paint);
    }
  }

  if (cellPx >= 8) lines(1, 1, _cellLine);
  lines(13, 2, _majorLine);
  if (boardEvery > 0) lines(boardEvery, 3, Colours.ink);
  final frame = Paint()
    ..color = Colours.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  canvas.drawRect(Rect.fromLTWH(left, gridTop, gridWidth, gridHeight), frame);

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
    cells.dispose();
  }
}

/// Each bead's code, centered in its cell; dark or light text by the same
/// luma rule as the pattern viewport.
void _paintCodes(
    Canvas canvas, BeadGrid g, Palette p, GridRect region, int cellPx, bool mirrored, Offset origin) {
  final painters = <int, TextPainter>{};
  TextPainter painter(int v) => painters.putIfAbsent(v, () {
        final color = p.colors[v - 1];
        final argb = color.argb;
        final luma = 0.299 * ((argb >> 16) & 0xFF) + 0.587 * ((argb >> 8) & 0xFF) + 0.114 * (argb & 0xFF);
        return TextPainter(
          text: TextSpan(
            text: color.code,
            style: TextStyle(fontSize: cellPx * 0.38, height: 1, color: luma > 150 ? Colours.ink : Colours.card),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
      });
  for (var y = 0; y < region.height; y++) {
    for (var x = 0; x < region.width; x++) {
      final v = g.at(region.x + x, region.y + y);
      if (v == 0) continue;
      final tp = painter(v);
      final column = mirrored ? region.width - 1 - x : x;
      tp.paint(
        canvas,
        origin + Offset(column * cellPx + (cellPx - tp.width) / 2, y * cellPx + (cellPx - tp.height) / 2),
      );
    }
  }
  for (final tp in painters.values) {
    tp.dispose();
  }
}
