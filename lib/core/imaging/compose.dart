import 'dart:math' as math;
import 'dart:typed_data';

import 'raster.dart';

enum FitMode { cover, contain }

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

/// Output pixels per source pixel when placing [src] on [outW]×[outH] per [c].
double composeScale(RgbaImage src, Composition c, int outW, int outH) {
  final base = c.fit == FitMode.cover
      ? math.max(outW / src.width, outH / src.height)
      : math.min(outW / src.width, outH / src.height);
  return base * c.zoom.clamp(1.0, 8.0);
}

/// Places [src] onto an [outW]×[outH] canvas per [c]. Pixels outside the
/// image are transparent. Downscaling averages the covered source area
/// (alpha-weighted); upscaling uses nearest neighbour.
RgbaImage composeToWork(RgbaImage src, Composition c, int outW, int outH) {
  final out = Uint8List(outW * outH * 4);
  if (src.width == 0 || src.height == 0) return RgbaImage(outW, outH, out);

  final sw = src.width, sh = src.height;
  final s = composeScale(src, c, outW, outH);
  final dw = sw * s, dh = sh * s;
  final x0 = _origin(dw, outW, c.offsetX, c.align);
  final y0 = _origin(dh, outH, c.offsetY, c.align);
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
