import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';

void main() {
  test('boardId', () {
    expect(boardId(0, 0), 'A1');
    expect(boardId(1, 2), 'B3');
    expect(boardId(5, 5), 'F6');
  });

  test('BoardType values', () {
    expect(BoardType.pegs52.pegs, 52);
    expect(BoardType.pegs78.maxPerSide, 4);
    expect(BoardType.pegs104.maxPerSide, 3);
  });

  test('layout ids and rects', () {
    final l = BoardLayout(BoardType.pegs52, cols: 2, rows: 2);
    expect(l.gridWidth, 104);
    expect(l.gridHeight, 104);
    expect(l.boardIds, ['A1', 'A2', 'B1', 'B2']);
    expect(l.rectOf('A2'), const GridRect(52, 0, 52, 52));
    expect(l.rectOf('B2'), const GridRect(52, 52, 52, 52));
    expect(() => l.rectOf('C1'), throwsArgumentError);
    expect(() => l.rectOf('zz'), throwsArgumentError);
  });

  test('layout limits', () {
    expect(BoardLayout(BoardType.pegs52, cols: 6, rows: 1).gridWidth, 312);
    expect(() => BoardLayout(BoardType.pegs52, cols: 7, rows: 1), throwsArgumentError);
    expect(BoardLayout(BoardType.pegs104, cols: 1, rows: 3).gridHeight, 312);
    expect(() => BoardLayout(BoardType.pegs104, cols: 1, rows: 4), throwsArgumentError);
    expect(() => BoardLayout(BoardType.pegs78, cols: 0, rows: 1), throwsArgumentError);
  });
}
