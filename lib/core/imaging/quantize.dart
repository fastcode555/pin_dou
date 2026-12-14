import '../color/lab.dart';
import '../color/matcher.dart';
import '../color/palette.dart';
import '../grid/bead_grid.dart';
import 'cells.dart';
import 'kmeans.dart';

/// Maps cell colors onto [palette]: k-means to [colorCount] (2..64) clusters,
/// each center snapped to its nearest palette color (ΔE2000, restricted to
/// [allowed] if given), then every cell takes the nearest of those chosen
/// colors — optionally with Floyd–Steinberg error diffusion in Lab.
BeadGrid quantize(CellSamples cells, Palette palette,
    {required int colorCount, List<int>? allowed, bool dither = false}) {
  final grid = BeadGrid(cells.width, cells.height, palette.id);
  final points = [for (final l in cells.labs) if (l != null) l];
  if (points.isEmpty) return grid;

  final centers = kmeansLab(points, colorCount.clamp(2, 64));
  final chosen = <int>{
    for (final c in centers) nearestIndex(c, palette, allowed: allowed),
  }.toList()
    ..sort();

  if (!dither) {
    final memo = <Lab, int>{};
    for (var i = 0; i < cells.labs.length; i++) {
      final l = cells.labs[i];
      if (l == null) continue;
      grid.cells[i] = 1 + memo.putIfAbsent(l, () => nearestIndex(l, palette, allowed: chosen));
    }
    return grid;
  }

  final w = cells.width, h = cells.height;
  final el = List<double>.filled(w * h, 0);
  final ea = List<double>.filled(w * h, 0);
  final eb = List<double>.filled(w * h, 0);
  void spread(int x, int y, double f, double dl, double da, double db) {
    if (x < 0 || x >= w || y >= h) return;
    final j = y * w + x;
    if (cells.labs[j] == null) return;
    el[j] += dl * f;
    ea[j] += da * f;
    eb[j] += db * f;
  }

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final l = cells.labs[i];
      if (l == null) continue;
      final want = Lab(l.l + el[i], l.a + ea[i], l.b + eb[i]);
      final idx = nearestIndex(want, palette, allowed: chosen);
      grid.cells[i] = idx + 1;
      final got = palette.colors[idx].lab;
      final dl = want.l - got.l, da = want.a - got.a, db = want.b - got.b;
      spread(x + 1, y, 7 / 16, dl, da, db);
      spread(x - 1, y + 1, 3 / 16, dl, da, db);
      spread(x, y + 1, 5 / 16, dl, da, db);
      spread(x + 1, y + 1, 1 / 16, dl, da, db);
    }
  }
  return grid;
}
