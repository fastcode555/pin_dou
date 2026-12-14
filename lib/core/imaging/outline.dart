import '../color/palette.dart';
import '../grid/bead_grid.dart';

/// Inward outline: every non-empty cell with an empty 4-neighbour inside the
/// grid takes the outline color (the grid border does not count as empty).
/// [colorIndex] defaults to the darkest (lowest L) color used in [g].
BeadGrid addOutline(BeadGrid g, Palette p, {int? colorIndex}) {
  final out = g.copy();
  final used = g.usedIndices;
  if (used.isEmpty) return out;
  final idx = colorIndex ??
      used.reduce((a, b) {
        final la = p.colors[a].lab.l, lb = p.colors[b].lab.l;
        return la < lb || (la == lb && a < b) ? a : b;
      });
  final w = g.width, h = g.height;
  final src = g.cells;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if (src[i] == 0) continue;
      final edge = (x > 0 && src[i - 1] == 0) ||
          (x < w - 1 && src[i + 1] == 0) ||
          (y > 0 && src[i - w] == 0) ||
          (y < h - 1 && src[i + w] == 0);
      if (edge) out.cells[i] = idx + 1;
    }
  }
  return out;
}
