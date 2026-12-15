import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/editor/edit_history.dart';
import 'package:pin_dou/core/editor/grid_edit.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';

void main() {
  GridEdit paint(BeadGrid g, int x, int value) => (GridEditBuilder(g)..set(x, 0, value)).build();

  test('undo and redo walk the edits', () {
    final g = BeadGrid(3, 1, 'p');
    final h = EditHistory();
    expect(h.canUndo, isFalse);
    expect(h.undo(g), isFalse);
    h.push(paint(g, 0, 1));
    h.push(paint(g, 1, 2));
    expect(g.cells, [1, 2, 0]);
    expect(h.undo(g), isTrue);
    expect(g.cells, [1, 0, 0]);
    expect(h.undo(g), isTrue);
    expect(g.cells, [0, 0, 0]);
    expect(h.canUndo, isFalse);
    expect(h.canRedo, isTrue);
    expect(h.redo(g), isTrue);
    expect(h.redo(g), isTrue);
    expect(g.cells, [1, 2, 0]);
    expect(h.redo(g), isFalse);
  });

  test('a new edit clears redo', () {
    final g = BeadGrid(3, 1, 'p');
    final h = EditHistory()..push(paint(g, 0, 1));
    h.undo(g);
    h.push(paint(g, 2, 3));
    expect(h.canRedo, isFalse);
    expect(g.cells, [0, 0, 3]);
  });

  test('empty edits are not recorded', () {
    final g = BeadGrid(1, 1, 'p');
    final h = EditHistory()..push(GridEditBuilder(g).build());
    expect(h.canUndo, isFalse);
    expect(h.topSerial, isNull);
  });

  test('keeps the newest 100 edits', () {
    final g = BeadGrid(1, 1, 'p');
    final h = EditHistory();
    for (var i = 1; i <= 120; i++) {
      h.push(paint(g, 0, i));
    }
    for (var i = 0; i < 100; i++) {
      expect(h.undo(g), isTrue);
    }
    expect(h.undo(g), isFalse);
    // The oldest kept edit started from the value left by edit 20.
    expect(g.at(0, 0), 20);
  });

  test('topSerial follows undo and redo', () {
    final g = BeadGrid(2, 1, 'p');
    final h = EditHistory();
    final a = paint(g, 0, 1);
    h.push(a);
    final b = paint(g, 1, 1);
    h.push(b);
    expect(h.topSerial, b.serial);
    h.undo(g);
    expect(h.topSerial, a.serial);
    h.undo(g);
    expect(h.topSerial, isNull);
    h.redo(g);
    expect(h.topSerial, a.serial);
    h.redo(g);
    expect(h.topSerial, b.serial);
  });

  test('undoing past the kept edits does not look like the saved grid', () {
    final g = BeadGrid(1, 1, 'p');
    final h = EditHistory(limit: 2);
    final first = paint(g, 0, 1);
    h.push(first);
    h.push(paint(g, 0, 2));
    h.push(paint(g, 0, 3));
    h.undo(g);
    h.undo(g);
    expect(h.canUndo, isFalse);
    expect(g.at(0, 0), 1);
    // A freshly opened grid has no edits (null); this one still has `first`.
    expect(h.topSerial, first.serial);
  });
}
