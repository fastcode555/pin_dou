import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/print_plan.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';

void main() {
  test('paper sizes', () {
    expect((Paper.a4.widthMm, Paper.a4.heightMm), (210, 297));
    expect((Paper.a3.widthMm, Paper.a3.heightMm), (297, 420));
  });

  test('52 on A4 is one page per board', () {
    final t = planPrint(BoardLayout(BoardType.pegs52, cols: 2, rows: 2), Paper.a4);
    expect(t.map((e) => e.boardId), ['A1', 'A2', 'B1', 'B2']);
    expect(t[3].cells, const GridRect(52, 52, 52, 52));
    expect((t[0].part, t[0].partsX, t[0].partsY), (0, 1, 1));
  });

  test('78 on A4 splits into 2', () {
    final t = planPrint(BoardLayout(BoardType.pegs78, cols: 1, rows: 1), Paper.a4);
    expect(t.length, 2);
    expect(t[0].cells, const GridRect(0, 0, 39, 78));
    expect(t[1].cells, const GridRect(39, 0, 39, 78));
    expect((t[0].partsX, t[0].partsY), (2, 1));
    expect(t.map((e) => e.part), [0, 1]);
  });

  test('104 on A4 splits into 2x2', () {
    final t = planPrint(BoardLayout(BoardType.pegs104, cols: 2, rows: 1), Paper.a4);
    expect(t.length, 8);
    expect(t.take(4).every((e) => e.boardId == 'A1'), isTrue);
    expect(t[1].cells, const GridRect(52, 0, 52, 52));
    expect(t[2].cells, const GridRect(0, 52, 52, 52));
    expect(t[4].boardId, 'A2');
    expect(t[4].cells, const GridRect(104, 0, 52, 52));
    expect((t[0].partsX, t[0].partsY), (2, 2));
  });

  test('78 and 104 on A3 are single pages', () {
    expect(planPrint(BoardLayout(BoardType.pegs78, cols: 1, rows: 1), Paper.a3).length, 1);
    final t = planPrint(BoardLayout(BoardType.pegs104, cols: 1, rows: 1), Paper.a3);
    expect(t.length, 1);
    expect(t[0].cells, const GridRect(0, 0, 104, 104));
  });

  test('uneven split keeps every cell exactly once', () {
    // A large pitch forces 3 columns (18/18/16) × 2 rows (26/26) on A4.
    final t = planPrint(BoardLayout(BoardType.pegs52, cols: 1, rows: 1), Paper.a4,
        pitchMm: 7.5);
    expect((t[0].partsX, t[0].partsY), (3, 2));
    expect([for (final e in t.where((e) => e.cells.y == 0)) e.cells.width], [18, 18, 16]);
    expect([for (final e in t.where((e) => e.cells.x == 0)) e.cells.height], [26, 26]);
    final covered = <int>{};
    for (final e in t) {
      for (var y = e.cells.y; y < e.cells.y + e.cells.height; y++) {
        for (var x = e.cells.x; x < e.cells.x + e.cells.width; x++) {
          expect(covered.add(y * 52 + x), isTrue, reason: 'cell ($x,$y) twice');
        }
      }
    }
    expect(covered.length, 52 * 52);
  });
}
