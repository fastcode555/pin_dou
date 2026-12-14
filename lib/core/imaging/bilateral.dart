import 'dart:math' as math;
import 'dart:typed_data';

import 'raster.dart';

enum Smoothing { off, weak, medium, strong }

const _params = {
  Smoothing.weak: (r: 2, sigmaS: 2.0, sigmaR: 20.0),
  Smoothing.medium: (r: 3, sigmaS: 3.0, sigmaR: 30.0),
  Smoothing.strong: (r: 4, sigmaS: 4.0, sigmaR: 45.0),
};

const _opaque = 128;
const _maxDistSq = 3 * 255 * 255;

/// Edge-preserving smoothing in RGB space. Pixels with alpha < 128 neither
/// contribute to neighbourhoods nor change.
RgbaImage bilateralFilter(RgbaImage src, Smoothing s) {
  final p = src.pixels;
  if (s == Smoothing.off) {
    return RgbaImage(src.width, src.height, Uint8List.fromList(p));
  }
  final prm = _params[s]!;
  final r = prm.r;
  final w = src.width, h = src.height;

  final spatial = Float64List((2 * r + 1) * (2 * r + 1));
  for (var dy = -r; dy <= r; dy++) {
    for (var dx = -r; dx <= r; dx++) {
      spatial[(dy + r) * (2 * r + 1) + dx + r] =
          math.exp(-(dx * dx + dy * dy) / (2 * prm.sigmaS * prm.sigmaS));
    }
  }
  final range = Float64List(_maxDistSq + 1);
  final denom = 2 * prm.sigmaR * prm.sigmaR;
  for (var d = 0; d <= _maxDistSq; d++) {
    range[d] = math.exp(-d / denom);
  }

  final out = Uint8List.fromList(p);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      if (p[i + 3] < _opaque) continue;
      final r0 = p[i], g0 = p[i + 1], b0 = p[i + 2];
      var sr = 0.0, sg = 0.0, sb = 0.0, sw = 0.0;
      for (var dy = -r; dy <= r; dy++) {
        final yy = y + dy;
        if (yy < 0 || yy >= h) continue;
        for (var dx = -r; dx <= r; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= w) continue;
          final j = (yy * w + xx) * 4;
          if (p[j + 3] < _opaque) continue;
          final dr = p[j] - r0, dg = p[j + 1] - g0, db = p[j + 2] - b0;
          final wt = spatial[(dy + r) * (2 * r + 1) + dx + r] *
              range[dr * dr + dg * dg + db * db];
          sr += p[j] * wt;
          sg += p[j + 1] * wt;
          sb += p[j + 2] * wt;
          sw += wt;
        }
      }
      out[i] = (sr / sw).round();
      out[i + 1] = (sg / sw).round();
      out[i + 2] = (sb / sw).round();
    }
  }
  return RgbaImage(w, h, out);
}
