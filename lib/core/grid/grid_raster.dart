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

/// Color drawn for beads outside the highlighted color.
const int dimmedArgb = 0xFFE4E4E4;

/// How a bead marked as placed is drawn: its color mixed three parts white.
int placedArgb(int argb) {
  int mix(int c) => (c + 3 * 255) ~/ 4;
  return 0xFF000000 | mix((argb >> 16) & 0xFF) << 16 | mix((argb >> 8) & 0xFF) << 8 | mix(argb & 0xFF);
}

/// Renders the cells of [r], one pixel per cell; empty cells are transparent.
///
/// With [highlight] (a palette index), beads of other colors are drawn
/// [dimmedArgb]. Beads for which [placed] (given the cell's row-major index
/// inside [r]) is true fade 75% toward white. [mirrored] flips columns, as
/// seen from the back of the board.
RgbaImage regionToRaster(BeadGrid g, Palette p, GridRect r,
    {int? highlight, bool Function(int local)? placed, bool mirrored = false}) {
  final out = Uint8List(r.width * r.height * 4);
  for (var y = 0; y < r.height; y++) {
    final row = (r.y + y) * g.width + r.x;
    for (var x = 0; x < r.width; x++) {
      final v = g.cells[row + x];
      if (v == 0) continue;
      var argb = highlight != null && v - 1 != highlight ? dimmedArgb : p.colors[v - 1].argb;
      if (placed != null && placed(y * r.width + x)) argb = placedArgb(argb);
      final i = (y * r.width + (mirrored ? r.width - 1 - x : x)) * 4;
      out[i] = (argb >> 16) & 0xFF;
      out[i + 1] = (argb >> 8) & 0xFF;
      out[i + 2] = argb & 0xFF;
      out[i + 3] = 255;
    }
  }
  return RgbaImage(r.width, r.height, out);
}
