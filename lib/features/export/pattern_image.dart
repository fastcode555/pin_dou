import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:image/image.dart' as img;

import '../../core/boards/usage.dart';
import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../../core/grid/grid_raster.dart';
import '../../res/colours.dart';
import '../common/format.dart';
import '../common/image_codec.dart';

/// Longest side of an exported image, in pixels.
const int maxImageSide = 8192;

/// Most pixels in the grid part of a whole-pattern image (about 96 MB while drawn).
const int maxImagePixels = 24000000;

/// Smallest cell, in pixels, that gets its bead's code printed.
const int codeCellPx = 18;

/// Most pixels in the grid part of a whole-pattern image raised to
/// [codeCellPx] so that it gets codes (about 192 MB while drawn).
const int maxCodedImagePixels = 48000000;

/// Background of the row and column number bands.
const int rulerArgb = 0xFFF3E6CC;

/// Edge of a legend chip whose color is almost white.
const int chipOutlineArgb = 0xFFCCCCCC;

const int _titlePx = 48;

/// Room kept under the grid for the title bar and the legend.
const int _reservePx = 1000;
const _cellLine = Color(0xFFCCCCCC);
const _majorLine = Color(0xFF555555);

/// Pixels per cell for an image of the whole pattern: up to 40, as large as
/// fits [maxImageSide] and [maxImagePixels]; at least 4. When that is too
/// small for codes, [codeCellPx] instead if it fits [maxImageSide] and
/// [maxCodedImagePixels], so that a pattern of up to 9 boards of 104 still
/// shows every bead's code.
int wholePatternCellPx(int columns, int rows) {
  final bySide = (maxImageSide - _reservePx) ~/ (math.max(columns, rows) + 2);
  final cells = (columns + 2) * (rows + 2);
  final byPixels = math.sqrt(maxImagePixels / cells).floor();
  final px = math.min(bySide, byPixels).clamp(4, 40);
  if (px < codeCellPx && bySide >= codeCellPx && codeCellPx * codeCellPx * cells <= maxCodedImagePixels) {
    return codeCellPx;
  }
  return px;
}

/// 「50×52 / 5色 / 共742颗」 for a [width]×[height] region using [rows].
String patternSummary(int width, int height, List<UsageRow> rows) {
  final beads = rows.fold<int>(0, (sum, r) => sum + r.count);
  return '$width×$height / ${rows.length}色 / 共${formatThousands(beads)}颗';
}

/// The cells in [region] at [cellPx] pixels per cell, laid out for sharing:
/// an optional 48 px [title] bar, a one-cell band of column numbers above and
/// below and row numbers left and right (counted from 1 within the region),
/// each bead's code from [codeCellPx] per cell, and under it a legend: the
/// [patternSummary] line and one chip per color, most used first.
/// [boardEvery] > 0 draws board lines every that many cells; [numberEvery] > 0
/// starts the numbers from 1 again every that many cells; [mirrored] flips
/// the cells left to right (the numbers still run left to right).
/// The caller disposes the image.
Future<ui.Image> renderPatternImage({
  required BeadGrid grid,
  required Palette palette,
  required GridRect region,
  required int cellPx,
  bool mirrored = false,
  int boardEvery = 0,
  int numberEvery = 0,
  String? title,
}) async {
  final top = title == null ? 0 : _titlePx;
  final c = cellPx.toDouble();
  final width = (region.width + 2) * cellPx;
  final gridBottom = top + (region.height + 2) * cellPx;
  final rows = usageRows(grid.counts(region), palette);
  final legend = _Legend(rows, patternSummary(region.width, region.height, rows), width);
  final height = gridBottom + legend.height;

  final cells = await rgbaToUiImage(regionToRaster(grid, palette, region, mirrored: mirrored));
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final left = c, gridTop = top + c;
  final gridWidth = region.width * c, gridHeight = region.height * c;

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
  _paintRulers(canvas, region, c, top.toDouble(), width.toDouble(), numberEvery);
  canvas.drawImageRect(
    cells,
    Rect.fromLTWH(0, 0, region.width.toDouble(), region.height.toDouble()),
    Rect.fromLTWH(left, gridTop, gridWidth, gridHeight),
    Paint()..filterQuality = FilterQuality.none,
  );

  if (cellPx >= codeCellPx) _paintCodes(canvas, grid, palette, region, cellPx, mirrored, Offset(left, gridTop));

  // Lines on cell boundaries, widest last: cells (from 8 px), every 13 cells,
  // boards, then the frame.
  void lines(int every, double lineWidth, Color color) {
    final paint = Paint()..color = color;
    final half = (lineWidth / 2).floorToDouble();
    for (var col = 0; col <= region.width; col += every) {
      canvas.drawRect(Rect.fromLTWH(left + col * c - half, gridTop, lineWidth, gridHeight), paint);
    }
    for (var r = 0; r <= region.height; r += every) {
      canvas.drawRect(Rect.fromLTWH(left, gridTop + r * c - half, gridWidth, lineWidth), paint);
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

  legend.paint(canvas, gridBottom.toDouble());

  final picture = recorder.endRecording();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
    cells.dispose();
    legend.dispose();
  }
}

/// PNG bytes of [image].
Future<Uint8List> encodePng(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

/// JPG bytes of [image] at [quality], encoded on another isolate.
Future<Uint8List> encodeJpg(ui.Image image, {int quality = 90}) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  return encodeJpgRgba(data!.buffer.asUint8List(), image.width, image.height, quality: quality);
}

/// JPG bytes of straight RGBA [rgba], [width]×[height]; see-through pixels
/// are laid on white. Runs on another isolate: a large image takes seconds.
Future<Uint8List> encodeJpgRgba(Uint8List rgba, int width, int height, {int quality = 90}) =>
    Isolate.run(() {
      final rgb = Uint8List(width * height * 3);
      for (var i = 0, o = 0; o < rgb.length; i += 4, o += 3) {
        final a = rgba[i + 3];
        for (var k = 0; k < 3; k++) {
          rgb[o + k] = a == 255 ? rgba[i + k] : (rgba[i + k] * a + 255 * (255 - a)) ~/ 255;
        }
      }
      final image = img.Image.fromBytes(width: width, height: height, bytes: rgb.buffer, numChannels: 3);
      return img.encodeJpg(image, quality: quality);
    });

/// The number bands around the grid: column numbers above and below, row
/// numbers left and right, each centered in its cell-sized slot; from 1 again
/// every [every] cells when [every] > 0.
void _paintRulers(Canvas canvas, GridRect region, double c, double top, double width, int every) {
  final band = Paint()..color = const Color(rulerArgb);
  final bottom = top + (region.height + 1) * c, sideHeight = (region.height + 2) * c;
  canvas
    ..drawRect(Rect.fromLTWH(0, top, width, c), band)
    ..drawRect(Rect.fromLTWH(0, bottom, width, c), band)
    ..drawRect(Rect.fromLTWH(0, top, c, sideHeight), band)
    ..drawRect(Rect.fromLTWH(width - c, top, c, sideHeight), band);

  // One size for every number, so that the widest fits its slot.
  int label(int i) => every > 0 ? i % every + 1 : i + 1;
  int largest(int count) => every > 0 ? math.min(count, every) : count;
  final digits = math.max(largest(region.width), largest(region.height)).toString().length;
  final style = TextStyle(fontSize: math.min(c * 0.5, c * 0.9 / digits), height: 1, color: Colours.ink);
  void number(int n, double x, double y) {
    final tp = TextPainter(text: TextSpan(text: '$n', style: style), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(x + (c - tp.width) / 2, y + (c - tp.height) / 2));
    tp.dispose();
  }

  for (var i = 0; i < region.width; i++) {
    final x = c + i * c;
    number(label(i), x, top);
    number(label(i), x, bottom);
  }
  for (var i = 0; i < region.height; i++) {
    final y = top + c + i * c;
    number(label(i), 0, y);
    number(label(i), width - c, y);
  }
}

double _luma(int argb) => 0.299 * ((argb >> 16) & 0xFF) + 0.587 * ((argb >> 8) & 0xFF) + 0.114 * (argb & 0xFF);

/// Text on a bead color: dark on light colors, white on dark ones (the
/// same rule as the pattern viewport).
Color _textOn(int argb) => _luma(argb) > 150 ? Colours.ink : Colours.card;

/// The block under the grid: the summary line, then one chip per color,
/// wrapped to the image width. Sizes follow the image width.
class _Legend {
  final double _unit;
  final TextPainter _summary;
  final List<(Rect, int, TextPainter)> _chips = [];
  late final int height;

  _Legend(List<UsageRow> rows, String summary, int width)
      : _unit = (width / 60).clamp(16, 64).toDouble(),
        _summary = TextPainter(
          text: TextSpan(
              text: summary,
              style: TextStyle(fontSize: (width / 60).clamp(16, 64), height: 1.2, color: Colours.ink)),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        ) {
    final u = _unit;
    _summary.layout(maxWidth: math.max(0, width - 2 * u));
    final chipHeight = (u * 1.6).roundToDouble(), gap = (u * 0.5).roundToDouble(), padX = (u * 0.6).roundToDouble();
    var x = u.roundToDouble(), y = (u + _summary.height + u * 0.6).roundToDouble();
    final right = width - u;
    for (final r in rows) {
      final tp = TextPainter(
        text: TextSpan(
          text: '${r.color.code} (${formatThousands(r.count)})',
          style: TextStyle(fontSize: u * 0.8, height: 1, color: _textOn(r.color.argb)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final chipWidth = (tp.width + 2 * padX).ceilToDouble();
      if (x + chipWidth > right && x > u.roundToDouble()) {
        x = u.roundToDouble();
        y += chipHeight + gap;
      }
      _chips.add((Rect.fromLTWH(x, y, chipWidth, chipHeight), r.color.argb, tp));
      x += chipWidth + gap;
    }
    final bottom = _chips.isEmpty ? u + _summary.height : y + chipHeight;
    height = (bottom + u).ceil();
  }

  void paint(Canvas canvas, double top) {
    final u = _unit;
    _summary.paint(canvas, Offset(u, top + u));
    for (final (rect, argb, tp) in _chips) {
      final r = rect.shift(Offset(0, top));
      final radius = Radius.circular(r.height / 2);
      if (_luma(argb) > 230) {
        canvas.drawRRect(RRect.fromRectAndRadius(r, radius), Paint()..color = const Color(chipOutlineArgb));
        canvas.drawRRect(
            RRect.fromRectAndRadius(r.deflate(2), Radius.circular(r.height / 2 - 2)), Paint()..color = Color(argb));
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(r, radius), Paint()..color = Color(argb));
      }
      tp.paint(canvas, Offset(r.left + (r.width - tp.width) / 2, r.top + (r.height - tp.height) / 2));
    }
  }

  void dispose() {
    _summary.dispose();
    for (final (_, _, tp) in _chips) {
      tp.dispose();
    }
  }
}

/// Each bead's code, centered in its cell; dark or light text by the same
/// luma rule as the pattern viewport.
void _paintCodes(
    Canvas canvas, BeadGrid g, Palette p, GridRect region, int cellPx, bool mirrored, Offset origin) {
  final painters = <int, TextPainter>{};
  TextPainter painter(int v) => painters.putIfAbsent(v, () {
        final color = p.colors[v - 1];
        return TextPainter(
          text: TextSpan(
            text: color.code,
            style: TextStyle(fontSize: cellPx * 0.38, height: 1, color: _textOn(color.argb)),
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
