import 'dart:math' as math;

import '../color/lab.dart';
import '../color/matcher.dart';
import '../color/palette.dart';
import '../grid/bead_grid.dart';
import 'cells.dart';
import 'kmeans.dart';

/// A reserved color is only spent on cells at least this far (ΔE76) from
/// every color chosen so far.
const double _salientDeltaE = 25;

/// Maps cell colors onto [palette]: k-means to [colorCount] (2..64) clusters,
/// each center snapped to its nearest palette color (ΔE2000, restricted to
/// [allowed] if given), then every cell takes the nearest of those chosen
/// colors — optionally with Floyd–Steinberg error diffusion in Lab.
///
/// From 8 colors, `min(2, colorCount ~/ 8)` of them are held back from
/// k-means and handed out one by one to the cell farthest from every chosen
/// color, when it is more than ΔE76 25 away: small details in a color of
/// their own (a catchlight, a red bow) keep it instead of taking the nearest
/// big area's color.
BeadGrid quantize(CellSamples cells, Palette palette,
    {required int colorCount, List<int>? allowed, bool dither = false}) {
  final grid = BeadGrid(cells.width, cells.height, palette.id);
  final points = [for (final l in cells.labs) if (l != null) l];
  if (points.isEmpty) return grid;

  final count = colorCount.clamp(2, 64);
  final reserved = count >= 8 ? math.min(2, count ~/ 8) : 0;
  final centers = kmeansLab(points, count - reserved);
  final picked = <int>{
    for (final c in centers) nearestIndex(c, palette, allowed: allowed),
  };
  if (reserved > 0) _addSalient(points.toSet().toList(), palette, picked, reserved, allowed);
  final chosen = picked.toList()..sort();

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

/// Adds up to [slots] palette colors to [picked], each for the point
/// farthest from every picked color, while that is beyond [_salientDeltaE].
void _addSalient(List<Lab> points, Palette palette, Set<int> picked, int slots, List<int>? allowed) {
  final nearest = List<double>.filled(points.length, double.infinity);
  void closer(int index) {
    final lab = palette.colors[index].lab;
    for (var i = 0; i < points.length; i++) {
      final d = deltaE76Sq(points[i], lab);
      if (d < nearest[i]) nearest[i] = d;
    }
  }

  picked.forEach(closer);
  for (var s = 0; s < slots; s++) {
    var far = 0;
    for (var i = 1; i < points.length; i++) {
      if (nearest[i] > nearest[far]) far = i;
    }
    if (nearest[far] <= _salientDeltaE * _salientDeltaE) return;
    final index = nearestIndex(points[far], palette, allowed: allowed);
    if (!picked.add(index)) return;
    closer(index);
  }
}
