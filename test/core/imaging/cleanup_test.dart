import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/cleanup.dart';

BeadGrid grid(int w, int h, List<int> cells) {
  final g = BeadGrid(w, h, 't');
  g.cells.setAll(0, cells);
  return g;
}

void main() {
  test('single orphan merges into surrounding color', () {
    final g = grid(3, 3, [2, 2, 2, 2, 1, 2, 2, 2, 2]);
    expect(removeOrphans(g, 2).cells, List.filled(9, 2));
    expect(g.at(1, 1), 1, reason: 'input must not be modified');
  });

  test('component at threshold survives', () {
    final g = grid(4, 3, [2, 2, 2, 2, 2, 1, 1, 2, 2, 2, 2, 2]);
    expect(removeOrphans(g, 2).cells, g.cells);
    expect(removeOrphans(g, 3).cells, List.filled(12, 2));
  });

  test('orphan surrounded by empty stays', () {
    final g = grid(3, 3, [0, 0, 0, 0, 1, 0, 0, 0, 0]);
    expect(removeOrphans(g, 2).cells, g.cells);
  });

  test('tie picks smaller value', () {
    final g = grid(3, 3, [0, 2, 0, 3, 5, 3, 0, 2, 0]);
    expect(removeOrphans(g, 2).at(1, 1), 2);
  });

  test('threshold 1 is no-op', () {
    final g = grid(3, 3, [2, 2, 2, 2, 1, 2, 2, 2, 2]);
    expect(removeOrphans(g, 1).cells, g.cells);
  });

  test('neighbor counts come from the original grid', () {
    // Two orphans side by side in different colors, each threshold-small:
    // [3][1][2][3] row in a field of 3 — 1 sees neighbors 3,3,3,2 → 3;
    // 2 sees 1(original),3,3,3 → 3.
    final g = grid(4, 3, [3, 3, 3, 3, 3, 1, 2, 3, 3, 3, 3, 3]);
    expect(removeOrphans(g, 2).cells, List.filled(12, 3));
  });
}
