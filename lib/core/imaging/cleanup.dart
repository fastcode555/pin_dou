import 'dart:typed_data';

import '../color/lab.dart';
import '../color/palette.dart';
import '../grid/bead_grid.dart';

/// A small component this far (ΔE76) from every neighbouring color is a
/// feature (a catchlight, a pupil), not noise.
const double keepContrastDeltaE = 50;

List<int> _neighbors(int i, int w, int h) {
  final x = i % w, y = i ~/ w;
  return [
    if (x > 0) i - 1,
    if (x < w - 1) i + 1,
    if (y > 0) i - w,
    if (y < h - 1) i + w,
  ];
}

/// Recolors every 4-connected same-color component smaller than [threshold]
/// to the most frequent non-empty, different color among its outer
/// 4-neighbours (ties → smaller cell value). Components with no such
/// neighbour are left alone.
///
/// Components are processed in row-major order of their first cell and
/// written back immediately, so later components see earlier merges
/// (a checkerboard collapses instead of swapping colors). Deterministic.
///
/// With [palette], a component at least [keepContrastDeltaE] from every
/// neighbouring color stays: it is a detail such as a catchlight.
BeadGrid removeOrphans(BeadGrid g, int threshold, {Palette? palette}) {
  final out = g.copy();
  if (threshold <= 1) return out;
  final w = g.width, h = g.height;
  final cells = out.cells;
  final visited = Uint8List(w * h);
  // Per-component stamp so a flood can pass through cells recolored earlier.
  final stamp = Int32List(w * h);
  var compId = 0;
  final component = <int>[];
  final stack = <int>[];

  for (var start = 0; start < cells.length; start++) {
    if (visited[start] == 1 || cells[start] == 0) continue;
    final color = cells[start];
    compId++;
    component.clear();
    stack
      ..clear()
      ..add(start);
    stamp[start] = compId;
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      component.add(i);
      visited[i] = 1;
      for (final j in _neighbors(i, w, h)) {
        if (stamp[j] != compId && cells[j] == color) {
          stamp[j] = compId;
          stack.add(j);
        }
      }
    }
    if (component.length >= threshold) continue;

    final votes = <int, int>{};
    for (final i in component) {
      for (final j in _neighbors(i, w, h)) {
        final v = cells[j];
        if (v != 0 && v != color) votes[v] = (votes[v] ?? 0) + 1;
      }
    }
    if (votes.isEmpty) continue;
    if (palette != null) {
      final own = palette.colors[color - 1].lab;
      const keep = keepContrastDeltaE * keepContrastDeltaE;
      if (votes.keys.every((v) => deltaE76Sq(own, palette.colors[v - 1].lab) >= keep)) continue;
    }
    var best = 0, bestCount = -1;
    for (final e in votes.entries) {
      if (e.value > bestCount || (e.value == bestCount && e.key < best)) {
        best = e.key;
        bestCount = e.value;
      }
    }
    for (final i in component) {
      cells[i] = best;
    }
  }
  return out;
}
