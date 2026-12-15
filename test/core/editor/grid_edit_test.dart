import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/editor/grid_edit.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';

void main() {
  test('builder keeps the first old value and reverts', () {
    final g = BeadGrid(3, 1, 'p');
    final b = GridEditBuilder(g)
      ..set(0, 0, 2)
      ..set(0, 0, 5)
      ..set(9, 9, 1);
    expect(g.at(0, 0), 5);
    expect(b.pending, {0: 5});
    final e = b.build();
    expect(e.indices, [0]);
    expect(e.before, [0]);
    expect(e.after, [5]);
    e.revertOn(g);
    expect(g.at(0, 0), 0);
    e.applyTo(g);
    expect(g.at(0, 0), 5);
  });

  test('builder revert restores every touched cell', () {
    final g = BeadGrid(3, 1, 'p')..set(1, 0, 4);
    final b = GridEditBuilder(g)
      ..set(0, 0, 2)
      ..set(1, 0, 3)
      ..set(1, 0, 7);
    expect(b.isEmpty, isFalse);
    b.revert();
    expect(g.cells, [0, 4, 0]);
  });

  test('setting a cell to its own value records nothing', () {
    final g = BeadGrid(2, 1, 'p')..set(0, 0, 3);
    final b = GridEditBuilder(g)..set(0, 0, 3);
    expect(b.isEmpty, isTrue);
    expect(b.build().isEmpty, isTrue);
  });

  test('every edit gets a new serial', () {
    final g = BeadGrid(2, 1, 'p');
    final a = GridEditBuilder(g).build();
    final b = (GridEditBuilder(g)..set(0, 0, 1)).build();
    expect(b.serial, greaterThan(a.serial));
  });

  test('lineCells walks every cell between two points', () {
    expect(lineCells(0, 0, 3, 1), [(x: 0, y: 0), (x: 1, y: 0), (x: 2, y: 1), (x: 3, y: 1)]);
    expect(lineCells(2, 2, 2, 2), [(x: 2, y: 2)]);
    expect(lineCells(3, 1, 0, 0).length, 4);
    expect(lineCells(0, 0, 0, 3), [(x: 0, y: 0), (x: 0, y: 1), (x: 0, y: 2), (x: 0, y: 3)]);
  });

  test('flood fill stays inside the 4-connected region', () {
    // 1 0 1
    // 0 1 0
    // 1 0 1
    final g = BeadGrid(3, 3, 'p');
    for (final (x, y) in [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)]) {
      g.set(x, y, 1);
    }
    final e = floodFill(g, 0, 0, 2);
    expect(e.indices, [0]);
    expect(g.cells, [2, 0, 1, 0, 1, 0, 1, 0, 1]);
    // The 0s around the centre form one region through no diagonal steps.
    final e2 = floodFill(g, 1, 0, 3);
    expect(e2.indices, [1]);
    e2.revertOn(g);
    e.revertOn(g);
    expect(g.cells, [1, 0, 1, 0, 1, 0, 1, 0, 1]);
  });

  test('flood fill spreads through a connected region', () {
    final g = BeadGrid(4, 2, 'p')..set(2, 0, 5);
    final e = floodFill(g, 0, 0, 1);
    expect(g.cells, [1, 1, 5, 1, 1, 1, 1, 1]);
    expect(e.indices.length, 7);
  });

  test('flood fill with the same value changes nothing', () {
    final g = BeadGrid(3, 3, 'p');
    expect(floodFill(g, 1, 1, 0).isEmpty, isTrue);
    expect(g.filledCount, 0);
  });

  test('flood fill outside the grid changes nothing', () {
    final g = BeadGrid(3, 3, 'p');
    expect(floodFill(g, 5, 1, 2).isEmpty, isTrue);
  });

  test('flood fill covers a 312×312 single-color grid', () {
    final g = BeadGrid(312, 312, 'p');
    final e = floodFill(g, 100, 200, 4);
    expect(e.indices.length, 97344);
    expect(g.cells.every((v) => v == 4), isTrue);
    e.revertOn(g);
    expect(g.filledCount, 0);
  });

  test('replace color swaps every cell of one color', () {
    final g = BeadGrid(3, 2, 'p');
    g.cells.setAll(0, [1, 2, 1, 0, 3, 1]);
    final e = replaceColor(g, from: 1, to: 4);
    expect(g.cells, [4, 2, 4, 0, 3, 4]);
    expect(e.indices, [0, 2, 5]);
    expect(replaceColor(g, from: 7, to: 2).isEmpty, isTrue);
    e.revertOn(g);
    expect(g.cells, [1, 2, 1, 0, 3, 1]);
  });
}
