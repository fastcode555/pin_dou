import '../color/palette.dart';
import '../grid/bead_grid.dart';
import 'cells.dart';

/// Inward outline: every non-empty cell with an empty 4-neighbour inside the
/// grid takes the outline color (the grid border does not count as empty).
/// [colorIndex] defaults to the darkest (lowest L) color used in [g].
BeadGrid addOutline(BeadGrid g, Palette p, {int? colorIndex}) {
  final out = g.copy();
  final idx = colorIndex ?? _darkestUsed(g, p);
  if (idx == null) return out;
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

/// Line cells (`cells.lines`) after cleanup: a line as dark as [inkLightness] (Lab L of the cell's
/// line color) or darker takes [colorIndex], by default the darkest color used in [g]; a lighter line
/// keeps its color from [quantized], the grid before cleanup, so thin lines are not merged away.
BeadGrid inkLines(BeadGrid g, BeadGrid quantized, CellSamples cells, Palette p,
    {required double inkLightness, int? colorIndex}) {
  final out = g.copy();
  final lines = cells.lines;
  if (lines == null) return out;
  final ink = colorIndex ?? _darkestUsed(g, p);
  for (var i = 0; i < out.cells.length; i++) {
    final lab = cells.labs[i];
    if (lines[i] == 0 || lab == null || out.cells[i] == 0) continue;
    out.cells[i] = ink != null && lab.l <= inkLightness ? ink + 1 : quantized.cells[i];
  }
  return out;
}

int? _darkestUsed(BeadGrid g, Palette p) {
  final used = g.usedIndices;
  if (used.isEmpty) return null;
  return used.reduce((a, b) {
    final la = p.colors[a].lab.l, lb = p.colors[b].lab.l;
    return la < lb || (la == lb && a < b) ? a : b;
  });
}
