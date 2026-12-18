import 'dart:math' as math;
import 'dart:typed_data';

import 'raster.dart';

enum FitMode { cover, contain }

/// Zoom range: below 1 the picture shrinks inside the board, leaving empty cells around it.
const double minZoom = 0.2, maxZoom = 8;

/// Placement along an axis where the image does not fill the board.
/// (Named GridAlign to avoid clashing with Flutter's Align widget.)
enum GridAlign { center, topLeft }

class Composition {
  final FitMode fit;
  final double zoom;
  final double offsetX;
  final double offsetY;
  final GridAlign align;

  const Composition({
    this.fit = FitMode.cover,
    this.zoom = 1.0,
    this.offsetX = 0,
    this.offsetY = 0,
    this.align = GridAlign.center,
  });

  Composition copyWith({FitMode? fit, double? zoom, double? offsetX, double? offsetY, GridAlign? align}) =>
      Composition(
        fit: fit ?? this.fit,
        zoom: zoom ?? this.zoom,
        offsetX: offsetX ?? this.offsetX,
        offsetY: offsetY ?? this.offsetY,
        align: align ?? this.align,
      );

  @override
  bool operator ==(Object other) =>
      other is Composition &&
      other.fit == fit &&
      other.zoom == zoom &&
      other.offsetX == offsetX &&
      other.offsetY == offsetY &&
      other.align == align;

  @override
  int get hashCode => Object.hash(fit, zoom, offsetX, offsetY, align);
}

double _origin(double drawn, int out, double offset, GridAlign align) {
  if (drawn > out) return (out - drawn) * (offset.clamp(-1.0, 1.0) + 1) / 2;
  return align == GridAlign.center ? (out - drawn) / 2 : 0;
}

double _scale(int srcW, int srcH, Composition c, int outW, int outH) {
  final base = c.fit == FitMode.cover
      ? math.max(outW / srcW, outH / srcH)
      : math.min(outW / srcW, outH / srcH);
  return base * c.zoom.clamp(minZoom, maxZoom);
}

/// Output pixels per source pixel when placing [src] on [outW]×[outH] per [c].
double composeScale(RgbaImage src, Composition c, int outW, int outH) =>
    _scale(src.width, src.height, c, outW, outH);

/// Where a [srcW]×[srcH] image lands on an [outW]×[outH] canvas (canvas units).
({double left, double top, double width, double height}) composeRect(
    int srcW, int srcH, Composition c, int outW, int outH) {
  final s = _scale(srcW, srcH, c, outW, outH);
  final w = srcW * s, h = srcH * s;
  return (
    left: _origin(w, outW, c.offsetX, c.align),
    top: _origin(h, outH, c.offsetY, c.align),
    width: w,
    height: h,
  );
}

/// Moves the image by [dx]/[dy] canvas units (positive = right/down). Only an axis
/// where the image overflows the canvas can move; offsets stay within [-1, 1].
Composition panComposition(Composition c,
    {required int srcW,
    required int srcH,
    required int outW,
    required int outH,
    required double dx,
    required double dy}) {
  final r = composeRect(srcW, srcH, c, outW, outH);
  double shift(double offset, double drawn, int out, double d) {
    if (drawn <= out) return offset;
    // origin = (out - drawn) * (offset + 1) / 2, so d(origin) = (out - drawn) / 2 * d(offset).
    return (offset.clamp(-1.0, 1.0) + 2 * d / (out - drawn)).clamp(-1.0, 1.0);
  }

  return c.copyWith(
    offsetX: shift(c.offsetX, r.width, outW, dx),
    offsetY: shift(c.offsetY, r.height, outH, dy),
  );
}

/// Multiplies the zoom by [factor], kept within [minZoom]..[maxZoom].
Composition zoomComposition(Composition c, double factor) =>
    c.copyWith(zoom: (c.zoom * factor).clamp(minZoom, maxZoom));

/// Cells of the [outW]×[outH] board the picture covers, per axis (rounded).
(int, int) patternCells(int srcW, int srcH, Composition c, int outW, int outH) {
  if (srcW == 0 || srcH == 0) return (0, 0);
  final r = composeRect(srcW, srcH, c, outW, outH);
  int span(double start, double size, int out) =>
      (math.min(out.toDouble(), start + size) - math.max(0.0, start)).clamp(0.0, out.toDouble()).round();
  return (span(r.left, r.width, outW), span(r.top, r.height, outH));
}

/// Expected bead count before cleanup and outline: cells whose centre falls on the image, on a pixel that is
/// at least half opaque. The centre stands in for the generator's "at least half of the cell opaque" rule,
/// so removed backgrounds are left out and the cost is one read per cell.
int estimateBeadCount(RgbaImage src, Composition c, int outW, int outH) {
  if (src.width == 0 || src.height == 0) return 0;
  final r = composeRect(src.width, src.height, c, outW, outH);
  // The source column (row) under each cell centre, or -1 off the image.
  List<int> under(double start, double size, int out, int srcSize) => [
        for (var i = 0; i < out; i++)
          i + 0.5 >= start && i + 0.5 < start + size
              ? ((i + 0.5 - start) / size * srcSize).floor().clamp(0, srcSize - 1)
              : -1,
      ];
  final xs = under(r.left, r.width, outW, src.width), ys = under(r.top, r.height, outH, src.height);
  final px = src.pixels;
  var n = 0;
  for (final y in ys) {
    if (y < 0) continue;
    for (final x in xs) {
      if (x >= 0 && px[(y * src.width + x) * 4 + 3] >= 128) n++;
    }
  }
  return n;
}

/// Places [src] onto an [outW]×[outH] canvas per [c]. Pixels outside the
/// image are transparent. Downscaling averages the covered source area
/// (alpha-weighted); upscaling uses nearest neighbour.
RgbaImage composeToWork(RgbaImage src, Composition c, int outW, int outH) {
  final out = Uint8List(outW * outH * 4);
  if (src.width == 0 || src.height == 0) return RgbaImage(outW, outH, out);

  final sw = src.width, sh = src.height;
  final s = composeScale(src, c, outW, outH);
  final rect = composeRect(sw, sh, c, outW, outH);
  final dw = rect.width, dh = rect.height;
  final x0 = rect.left, y0 = rect.top;
  final sp = src.pixels;

  for (var oy = 0; oy < outH; oy++) {
    final cy = oy + 0.5 - y0;
    if (cy < 0 || cy >= dh) continue;
    for (var ox = 0; ox < outW; ox++) {
      final cx = ox + 0.5 - x0;
      if (cx < 0 || cx >= dw) continue;
      final o = (oy * outW + ox) * 4;
      if (s >= 1) {
        final sx = math.min(sw - 1, (cx / s).floor());
        final sy = math.min(sh - 1, (cy / s).floor());
        final i = (sy * sw + sx) * 4;
        out.setRange(o, o + 4, sp, i);
        continue;
      }
      // Source rectangle covered by this output pixel.
      final xs = math.max(0, ((ox - x0) / s).floor());
      final xe = math.min(sw, ((ox + 1 - x0) / s).ceil());
      final ys = math.max(0, ((oy - y0) / s).floor());
      final ye = math.min(sh, ((oy + 1 - y0) / s).ceil());
      var r = 0, g = 0, b = 0, a = 0, n = 0;
      for (var y = ys; y < ye; y++) {
        for (var x = xs; x < xe; x++) {
          final i = (y * sw + x) * 4;
          final pa = sp[i + 3];
          r += sp[i] * pa;
          g += sp[i + 1] * pa;
          b += sp[i + 2] * pa;
          a += pa;
          n++;
        }
      }
      if (n == 0 || a == 0) continue;
      out[o] = (r / a).round();
      out[o + 1] = (g / a).round();
      out[o + 2] = (b / a).round();
      out[o + 3] = (a / n).round();
    }
  }
  return RgbaImage(outW, outH, out);
}
