import 'dart:typed_data';

import '../color/palette.dart';
import '../imaging/raster.dart';
import 'bead_grid.dart';

/// Renders [g] with [cellPx]×[cellPx] pixels per cell; empty cells are transparent.
RgbaImage gridToRaster(BeadGrid g, Palette p, {int cellPx = 1}) {
  final w = g.width * cellPx, h = g.height * cellPx;
  final out = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final gy = y ~/ cellPx;
    for (var x = 0; x < w; x++) {
      final v = g.at(x ~/ cellPx, gy);
      if (v == 0) continue;
      final c = p.colors[v - 1];
      final i = (y * w + x) * 4;
      out[i] = c.r;
      out[i + 1] = c.g;
      out[i + 2] = c.b;
      out[i + 3] = 255;
    }
  }
  return RgbaImage(w, h, out);
}
