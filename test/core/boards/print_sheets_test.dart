import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/print_plan.dart';
import 'package:pin_dou/core/boards/print_sheets.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';

void main() {
  BoardLayout layout(BoardType type, int cols, int rows) => BoardLayout(type, cols: cols, rows: rows);

  test('one A4 sheet per 52 board', () {
    final s = planSheets(layout(BoardType.pegs52, 2, 1), Paper.a4, pitchMm: 2.6);
    expect([for (final x in s) x.label], ['A1', 'A2']);
    for (final x in s) {
      expect([x.columns, x.rows], [52, 52]);
      expect(x.cellMm, 2.6);
      expect(x.leftMm, closeTo(37.4, 1e-9));
      expect(x.topMm, printMarginMm + printHeaderMm);
    }
    expect([s[1].sourceX(0), s[1].sourceY(0)], [52, 0]);
  });

  test('cells are the calibrated pitch', () {
    final s = planSheets(layout(BoardType.pegs52, 1, 1), Paper.a4, pitchMm: 2.65).single;
    expect(s.cellMm, 2.65);
    expect(s.leftMm, closeTo((210 - 52 * 2.65) / 2, 1e-9));
  });

  test('78 boards split in two on A4 with join edges', () {
    final s = planSheets(layout(BoardType.pegs78, 1, 1), Paper.a4, pitchMm: 2.6);
    expect([for (final x in s) x.label], ['A1-1', 'A1-2']);
    expect([for (final x in s) x.columns], [39, 39]);
    expect([for (final x in s) x.rows], [78, 78]);
    expect([s[0].joinsLeft, s[0].joinsRight, s[0].joinsAbove, s[0].joinsBelow], [false, true, false, false]);
    expect([s[1].joinsLeft, s[1].joinsRight], [true, false]);
    expect(s[1].sourceX(0), 39);
    expect(s[1].boardColumn, 39);
  });

  test('104 boards split 2×2 on A4 and fit one A3 page', () {
    final a4 = planSheets(layout(BoardType.pegs104, 1, 1), Paper.a4, pitchMm: 2.6);
    expect(a4.length, 4);
    for (final x in a4) {
      expect([x.columns, x.rows], [52, 52]);
    }
    expect([a4[3].joinsLeft, a4[3].joinsAbove, a4[3].joinsRight, a4[3].joinsBelow], [true, true, false, false]);
    expect([a4[3].sourceX(0), a4[3].sourceY(0)], [52, 52]);
    final a3 = planSheets(layout(BoardType.pegs104, 1, 1), Paper.a3, pitchMm: 2.6).single;
    expect([a3.columns, a3.rows, a3.label], [104, 104, 'A1']);
  });

  test("mirrored split board starts from the board's right edge", () {
    final s = planSheets(layout(BoardType.pegs78, 1, 1), Paper.a4, pitchMm: 2.6, mirrored: true);
    expect([s[0].sourceX(0), s[0].sourceX(38)], [77, 39]);
    expect(s[1].sourceX(0), 38);
    expect(s[1].sourceX(38), 0);
    expect(s[0].sourceY(5), 5);

    final two = planSheets(layout(BoardType.pegs52, 2, 1), Paper.a4, pitchMm: 2.6, mirrored: true);
    expect([for (final x in two) x.label], ['A1', 'A2']);
    expect(two[1].sourceX(0), 52 + 51);
    expect(two[1].sourceX(51), 52);
  });

  test('bold lines every 13 cells from the board edge', () {
    final s = planSheets(layout(BoardType.pegs78, 1, 1), Paper.a4, pitchMm: 2.6)[1];
    expect(s.boldColumnLine(0), isTrue);
    expect(s.boldColumnLine(13), isTrue);
    expect(s.boldColumnLine(39), isTrue);
    expect(s.boldColumnLine(1), isFalse);
    expect(s.boldRowLine(26), isTrue);
    expect(s.boldRowLine(25), isFalse);
  });

  test('empty boards are skipped', () {
    final l = layout(BoardType.pegs52, 2, 1);
    final g = BeadGrid(104, 52, 'mard-221')..set(3, 4, 1);
    expect(emptyBoards(g, l), {'A2'});
    final s = planSheets(l, Paper.a4, pitchMm: 2.6, skip: emptyBoards(g, l));
    expect([for (final x in s) x.label], ['A1']);
  });
}
