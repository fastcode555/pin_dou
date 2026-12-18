import 'dart:math' as math;
import 'dart:typed_data';

import '../color/lab.dart';
import 'raster.dart';

/// Per-cell color samples, row-major; `null` = empty cell.
class CellSamples {
  final int width;
  final int height;
  final List<Lab?> labs;

  /// 1 for line cells (see `sampleCells`' lineMask), null when no line mask was given.
  final Uint8List? lines;

  CellSamples(this.width, this.height, this.labs, [this.lines]);
}

/// Two pixel groups closer than this (ΔE76) are one color: the cell keeps its mean.
const double majorityDeltaE = 20;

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
///
/// With [majority], the opaque pixels are split into two groups (2-means in
/// linear RGB); when the group means differ by at least [majorityDeltaE] the
/// cell takes the mean of the larger group (the darker one on a tie).
///
/// With [lineMask] (one byte per work pixel, see `darkLineMask`), a cell whose
/// line pixels make up at least [lineCoverage] of its opaque pixels is a line
/// cell: it is marked in `lines` and takes the mean of its line pixels.
CellSamples sampleCells(RgbaImage work, int gridW, int gridH,
    {bool majority = false, Uint8List? lineMask, double lineCoverage = 0.3}) {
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
  final lines = lineMask == null ? null : Uint8List(gridW * gridH);
  final total = k * k;
  // Linear RGB of the current cell's opaque pixels, and whether each is a line pixel.
  final px = Float64List(total * 3);
  final onLine = Uint8List(total);
  for (var gy = 0; gy < gridH; gy++) {
    for (var gx = 0; gx < gridW; gx++) {
      var n = 0, nLine = 0;
      for (var y = gy * k; y < gy * k + k; y++) {
        for (var x = gx * k; x < gx * k + k; x++) {
          final j = y * work.width + x, i = j * 4;
          if (p[i + 3] < 128) continue;
          px[n * 3] = _toLinear[p[i]];
          px[n * 3 + 1] = _toLinear[p[i + 1]];
          px[n * 3 + 2] = _toLinear[p[i + 2]];
          final l = lineMask != null && lineMask[j] != 0;
          onLine[n] = l ? 1 : 0;
          if (l) nLine++;
          n++;
        }
      }
      if (n * 2 < total) continue;
      final cell = gy * gridW + gx;
      if (lines != null && nLine > 0 && nLine >= lineCoverage * n) {
        lines[cell] = 1;
        labs[cell] = _mean(px, n, (i) => onLine[i] == 1);
      } else if (majority) {
        labs[cell] = _majority(px, n);
      } else {
        labs[cell] = _mean(px, n, (_) => true);
      }
    }
  }
  return CellSamples(gridW, gridH, labs, lines);
}

Lab _lab(double r, double g, double b) => rgbToLab(_toSrgb(r), _toSrgb(g), _toSrgb(b));

Lab _mean(Float64List px, int n, bool Function(int) take) {
  var r = 0.0, g = 0.0, b = 0.0;
  var m = 0;
  for (var i = 0; i < n; i++) {
    if (!take(i)) continue;
    r += px[i * 3];
    g += px[i * 3 + 1];
    b += px[i * 3 + 2];
    m++;
  }
  return _lab(r / m, g / m, b / m);
}

double _luma(Float64List px, int i) => 0.2126 * px[i * 3] + 0.7152 * px[i * 3 + 1] + 0.0722 * px[i * 3 + 2];

/// 2-means seeded with the darkest and brightest pixel, 4 rounds.
Lab _majority(Float64List px, int n) {
  var lo = 0, hi = 0;
  for (var i = 1; i < n; i++) {
    if (_luma(px, i) < _luma(px, lo)) lo = i;
    if (_luma(px, i) > _luma(px, hi)) hi = i;
  }
  final c = [
    [px[lo * 3], px[lo * 3 + 1], px[lo * 3 + 2]],
    [px[hi * 3], px[hi * 3 + 1], px[hi * 3 + 2]],
  ];
  final group = Uint8List(n);
  for (var round = 0; round < 4; round++) {
    final sum = [
      [0.0, 0.0, 0.0],
      [0.0, 0.0, 0.0],
    ];
    final count = [0, 0];
    for (var i = 0; i < n; i++) {
      double d(List<double> m) {
        final dr = px[i * 3] - m[0], dg = px[i * 3 + 1] - m[1], db = px[i * 3 + 2] - m[2];
        return dr * dr + dg * dg + db * db;
      }

      final gi = d(c[1]) < d(c[0]) ? 1 : 0;
      group[i] = gi;
      count[gi]++;
      for (var ch = 0; ch < 3; ch++) {
        sum[gi][ch] += px[i * 3 + ch];
      }
    }
    for (var gi = 0; gi < 2; gi++) {
      if (count[gi] > 0) c[gi] = [for (var ch = 0; ch < 3; ch++) sum[gi][ch] / count[gi]];
    }
  }
  var n1 = 0;
  for (var i = 0; i < n; i++) {
    n1 += group[i];
  }
  final n0 = n - n1;
  if (n0 == 0 || n1 == 0) return _mean(px, n, (_) => true);
  final a = _lab(c[0][0], c[0][1], c[0][2]), b = _lab(c[1][0], c[1][1], c[1][2]);
  if (deltaE76Sq(a, b) < majorityDeltaE * majorityDeltaE) return _mean(px, n, (_) => true);
  if (n1 == n0) return a.l <= b.l ? a : b;
  return n1 > n0 ? b : a;
}
