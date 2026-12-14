import 'dart:math' as math;
import 'dart:typed_data';

import '../color/lab.dart';
import 'raster.dart';

/// Per-cell color samples, row-major; `null` = empty cell.
class CellSamples {
  final int width;
  final int height;
  final List<Lab?> labs;

  CellSamples(this.width, this.height, this.labs);
}

final Float64List _toLinear = Float64List.fromList([
  for (var v = 0; v < 256; v++)
    v / 255 <= 0.04045
        ? v / 255 / 12.92
        : math.pow((v / 255 + 0.055) / 1.055, 2.4).toDouble(),
]);

int _toSrgb(double linear) {
  final c = linear <= 0.0031308
      ? linear * 12.92
      : 1.055 * math.pow(linear, 1 / 2.4) - 0.055;
  return (c * 255).round().clamp(0, 255);
}

/// Samples [work] into a [gridW]×[gridH] grid. Each cell covers a k×k block
/// (k integer). A cell whose opaque pixels (alpha ≥ 128) are fewer than half
/// is empty; otherwise its color is the mean of the opaque pixels
/// (averaged in linear-light RGB, then converted to Lab).
CellSamples sampleCells(RgbaImage work, int gridW, int gridH) {
  if (gridW <= 0 ||
      gridH <= 0 ||
      work.width % gridW != 0 ||
      work.height % gridH != 0 ||
      work.width ~/ gridW != work.height ~/ gridH) {
    throw ArgumentError(
        'work ${work.width}x${work.height} is not an integer multiple of grid ${gridW}x$gridH');
  }
  final k = work.width ~/ gridW;
  final p = work.pixels;
  final labs = List<Lab?>.filled(gridW * gridH, null);
  final total = k * k;
  for (var gy = 0; gy < gridH; gy++) {
    for (var gx = 0; gx < gridW; gx++) {
      var r = 0.0, g = 0.0, b = 0.0;
      var n = 0;
      for (var y = gy * k; y < gy * k + k; y++) {
        for (var x = gx * k; x < gx * k + k; x++) {
          final i = (y * work.width + x) * 4;
          if (p[i + 3] < 128) continue;
          r += _toLinear[p[i]];
          g += _toLinear[p[i + 1]];
          b += _toLinear[p[i + 2]];
          n++;
        }
      }
      if (n * 2 < total) continue;
      labs[gy * gridW + gx] =
          rgbToLab(_toSrgb(r / n), _toSrgb(g / n), _toSrgb(b / n));
    }
  }
  return CellSamples(gridW, gridH, labs);
}
