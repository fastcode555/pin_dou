import 'dart:math' as math;
import 'dart:typed_data';

import 'raster.dart';

/// How much darker than its closed surroundings (luma 0–255) a pixel must be to count as a line.
int lineContrast(int strength) => (70 - 0.5 * strength.clamp(0, 100)).round();

/// Share of a cell's opaque pixels that must be line pixels for the cell to become a line cell.
double lineCoverage(int strength) => (400 - 3 * strength.clamp(0, 100)) / 1000;

/// Line cells whose line color is at most this dark (Lab L) are inked with the darkest color.
double inkLightness(int strength) => 25 + 0.3 * strength.clamp(0, 100);

/// One byte per pixel, 1 on thin dark lines: opaque pixels at least [lineContrast] darker than the
/// grey-level closing of the luma with a (2·[radius]+1)² square, so dark features up to about
/// 2·[radius] px wide (lines, pupils) are found and large dark areas are not. Transparent pixels
/// count as white and are never lines.
Uint8List darkLineMask(RgbaImage img, {required int radius, required int strength}) {
  final w = img.width, h = img.height, p = img.pixels;
  final luma = Uint8List(w * h);
  for (var i = 0; i < w * h; i++) {
    luma[i] = p[i * 4 + 3] < 128 ? 255 : ((299 * p[i * 4] + 587 * p[i * 4 + 1] + 114 * p[i * 4 + 2]) ~/ 1000);
  }
  final r = math.max(1, radius);
  final closed = _filter(_filter(luma, w, h, r, math.max), w, h, r, math.min);
  final t = lineContrast(strength);
  final out = Uint8List(w * h);
  for (var i = 0; i < w * h; i++) {
    if (p[i * 4 + 3] >= 128 && closed[i] - luma[i] >= t) out[i] = 1;
  }
  return out;
}

/// Separable square max/min filter; the window is clipped at the image border.
Uint8List _filter(Uint8List src, int w, int h, int r, int Function(int, int) pick) {
  final tmp = Uint8List(w * h), out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var v = src[y * w + x];
      for (var d = math.max(0, x - r); d <= math.min(w - 1, x + r); d++) {
        v = pick(v, src[y * w + d]);
      }
      tmp[y * w + x] = v;
    }
  }
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var v = tmp[y * w + x];
      for (var d = math.max(0, y - r); d <= math.min(h - 1, y + r); d++) {
        v = pick(v, tmp[d * w + x]);
      }
      out[y * w + x] = v;
    }
  }
  return out;
}
