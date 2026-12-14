import 'dart:typed_data';

import '../grid/bead_grid.dart';

/// Recolors every 4-connected same-color component smaller than [threshold]
/// to the most frequent non-empty, different color among its outer
/// 4-neighbours (ties → smaller cell value). Components with no such
/// neighbour are left alone. Neighbours are read from the original grid.
BeadGrid removeOrphans(BeadGrid g, int threshold) {
  final out = g.copy();
  if (threshold <= 1) return out;
  final w = g.width, h = g.height;
  final src = g.cells;
  final visited = Uint8List(w * h);
  final component = <int>[];
  final stack = <int>[];

  for (var start = 0; start < src.length; start++) {
    if (visited[start] == 1 || src[start] == 0) continue;
    final color = src[start];
    component.clear();
    stack
      ..clear()
      ..add(start);
    visited[start] = 1;
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      component.add(i);
      final x = i % w, y = i ~/ w;
      for (final j in [
        if (x > 0) i - 1,
        if (x < w - 1) i + 1,
        if (y > 0) i - w,
        if (y < h - 1) i + w,
      ]) {
        if (visited[j] == 0 && src[j] == color) {
          visited[j] = 1;
          stack.add(j);
        }
      }
    }
    if (component.length >= threshold) continue;

    final votes = <int, int>{};
    for (final i in component) {
      final x = i % w, y = i ~/ w;
      for (final j in [
        if (x > 0) i - 1,
        if (x < w - 1) i + 1,
        if (y > 0) i - w,
        if (y < h - 1) i + w,
      ]) {
        final v = src[j];
        if (v != 0 && v != color) votes[v] = (votes[v] ?? 0) + 1;
      }
    }
    if (votes.isEmpty) continue;
    var best = 0, bestCount = -1;
    for (final e in votes.entries) {
      if (e.value > bestCount || (e.value == bestCount && e.key < best)) {
        best = e.key;
        bestCount = e.value;
      }
    }
    for (final i in component) {
      out.cells[i] = best;
    }
  }
  return out;
}
