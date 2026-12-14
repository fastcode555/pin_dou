import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';

void main() {
  test('new grid is empty', () {
    final g = BeadGrid(3, 2, 't');
    expect(g.width, 3);
    expect(g.height, 2);
    expect(g.paletteId, 't');
    expect(g.filledCount, 0);
    expect(g.counts(), isEmpty);
    expect(g.usedIndices, isEmpty);
  });

  test('set/at and counts', () {
    final g = BeadGrid(3, 2, 't')
      ..set(0, 0, 1)
      ..set(1, 0, 1)
      ..set(2, 1, 3);
    expect(g.at(1, 0), 1);
    expect(g.at(0, 1), 0);
    expect(g.counts(), {0: 2, 2: 1});
    expect(g.counts(const GridRect(1, 0, 2, 2)), {0: 1, 2: 1});
    expect(g.filledCount, 3);
    expect(g.usedIndices, {0, 2});
  });

  test('mirrored flips horizontally', () {
    final g = BeadGrid(3, 2, 't')..set(0, 0, 1);
    final m = g.mirrored();
    expect(m.at(2, 0), 1);
    expect(m.at(0, 0), 0);
    expect(g.at(0, 0), 1);
  });

  test('copy is independent', () {
    final g = BeadGrid(2, 2, 't')..set(0, 0, 1);
    final c = g.copy()..set(0, 0, 2);
    expect(g.at(0, 0), 1);
    expect(c.at(0, 0), 2);
  });

  test('out of range throws', () {
    final g = BeadGrid(3, 2, 't');
    expect(() => g.at(3, 0), throwsRangeError);
    expect(() => g.set(0, -1, 1), throwsRangeError);
  });

  test('GridRect equality', () {
    expect(const GridRect(1, 2, 3, 4), const GridRect(1, 2, 3, 4));
    expect(const GridRect(1, 2, 3, 4) == const GridRect(1, 2, 3, 5), isFalse);
  });
}
