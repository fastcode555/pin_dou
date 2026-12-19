import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/progress.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';

void main() {
  final twoBoards = BoardLayout(BoardType.pegs52, cols: 2, rows: 1);

  BeadGrid filled(BoardLayout l) =>
      BeadGrid(l.gridWidth, l.gridHeight, 'p')..cells.fillRange(0, l.gridWidth * l.gridHeight, 1);

  test('marks and counts per board', () {
    final g = filled(twoBoards);
    final p = BoardProgress(twoBoards)..setPlaced('A2', 0, true);
    expect(p.isPlaced('A2', 0), isTrue);
    expect(p.isPlaced('A1', 0), isFalse);
    expect(boardTally(g, p, 'A2'), (placed: 1, total: 2704));
    expect(boardTally(g, p, 'A1'), (placed: 0, total: 2704));
    expect(projectTally(g, p), (placed: 1, total: 5408));
    p.setPlaced('A2', 0, false);
    expect(p.isEmpty, isTrue);
  });

  test('boardKey changes only with its own board marks', () {
    final p = BoardProgress(twoBoards);
    final a1 = p.boardKey('A1'), a2 = p.boardKey('A2');
    p.setPlaced('A2', 5, true);
    expect(p.boardKey('A1'), a1);
    expect(p.boardKey('A2'), isNot(a2));
    p.setPlaced('A2', 5, false);
    expect(p.boardKey('A2'), a2, reason: 'clearing the mark gives the same key back');
  });

  test('empty cells do not count', () {
    final g = filled(twoBoards)..set(52, 0, 0);
    final p = BoardProgress(twoBoards)..setPlaced('A2', 0, true);
    expect(boardTally(g, p, 'A2'), (placed: 0, total: 2703));
  });

  test('progress json round-trips', () {
    final l = BoardLayout(BoardType.pegs78, cols: 2, rows: 2);
    final p = BoardProgress(l)
      ..setPlaced('B2', 6083, true)
      ..setPlaced('A1', 5, true)
      ..setPlaced('A2', 7, true)
      ..setPlaced('A2', 7, false);
    final json = p.toJson();
    expect((jsonDecode(json) as Map).keys, unorderedEquals(['A1', 'B2']));
    final back = BoardProgress.fromJson(json, l);
    expect(back.isPlaced('B2', 6083), isTrue);
    expect(back.isPlaced('A1', 5), isTrue);
    expect(back.isPlaced('A1', 4), isFalse);
    expect(back.isPlaced('A2', 7), isFalse);
    expect(BoardProgress(l).toJson(), '{}');
  });

  test('unreadable progress json gives no progress', () {
    for (final bad in ['oops', '{"Z9": "AAAA"}', '{"A1": "AAAA"}', '[1]', '{"A1": 3}', '{"A1": "!!"}', '']) {
      expect(BoardProgress.fromJson(bad, twoBoards).isEmpty, isTrue, reason: bad);
    }
  });

  test('bits past the last peg are ignored', () {
    final l = BoardLayout(BoardType.pegs78, cols: 1, rows: 1);
    // 78 × 78 = 6084 pegs fill 760.5 bytes; the top half of the last byte is padding.
    final bytes = Uint8List(761)..[760] = 0xF0;
    expect(BoardProgress.fromJson(jsonEncode({'A1': base64Encode(bytes)}), l).isEmpty, isTrue);
  });

  test('clearGridCells clears only the edited cells', () {
    final p = BoardProgress(twoBoards)
      ..setPlaced('A1', 0, true)
      ..setPlaced('A2', 0, true)
      ..setPlaced('A2', 53, true);
    p.clearGridCells([52]); // (x 52, y 0) is A2's first peg
    expect(p.isPlaced('A2', 0), isFalse);
    expect(p.isPlaced('A2', 53), isTrue);
    expect(p.isPlaced('A1', 0), isTrue);
    p.clearGridCells([104 + 53]); // (x 53, y 1) is A2's peg 52 + 1
    expect(p.isPlaced('A2', 53), isFalse);
  });

  test('copy does not share marks', () {
    final p = BoardProgress(twoBoards)..setPlaced('A1', 3, true);
    final c = p.copy()..setPlaced('A1', 3, false);
    expect(p.isPlaced('A1', 3), isTrue);
    expect(c.isEmpty, isTrue);
  });

  test('percentOf floors and treats an empty board as done', () {
    expect(percentOf((placed: 1, total: 3)), 33);
    expect(percentOf((placed: 0, total: 0)), 100);
    expect(percentOf((placed: 2703, total: 2704)), 99);
    expect(percentOf((placed: 2, total: 2)), 100);
  });
}
