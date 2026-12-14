import '../grid/bead_grid.dart';

enum BoardType {
  pegs52(52, 6),
  pegs78(78, 4),
  pegs104(104, 3);

  final int pegs;

  /// Max boards per side, keeping the grid ≤ 312 cells.
  final int maxPerSide;

  const BoardType(this.pegs, this.maxPerSide);
}

/// Row letter + 1-based column, e.g. `boardId(1, 2) == 'B3'`.
String boardId(int row, int col) => '${String.fromCharCode(65 + row)}${col + 1}';

final RegExp _idPattern = RegExp(r'^([A-Z])(\d+)$');

class BoardLayout {
  final BoardType type;
  final int cols;
  final int rows;

  BoardLayout(this.type, {required this.cols, required this.rows}) {
    if (cols < 1 || cols > type.maxPerSide || rows < 1 || rows > type.maxPerSide) {
      throw ArgumentError(
          '${cols}x$rows boards out of range 1..${type.maxPerSide} for ${type.pegs} pegs');
    }
  }

  int get gridWidth => type.pegs * cols;
  int get gridHeight => type.pegs * rows;

  /// Row-major: A1, A2, …, B1, …
  List<String> get boardIds => [
        for (var r = 0; r < rows; r++)
          for (var c = 0; c < cols; c++) boardId(r, c),
      ];

  GridRect rectOf(String id) {
    final m = _idPattern.firstMatch(id);
    if (m != null) {
      final row = m.group(1)!.codeUnitAt(0) - 65;
      final col = int.parse(m.group(2)!) - 1;
      if (row < rows && col >= 0 && col < cols) {
        return GridRect(col * type.pegs, row * type.pegs, type.pegs, type.pegs);
      }
    }
    throw ArgumentError.value(id, 'id', 'unknown board');
  }
}
