import '../grid/bead_grid.dart';
import 'board_layout.dart';
import 'sizing.dart';

/// Portrait paper sizes.
enum Paper {
  a4(210, 297),
  a3(297, 420);

  final double widthMm;
  final double heightMm;

  const Paper(this.widthMm, this.heightMm);
}

/// One printed page: a whole board or one part of it.
class PrintTile {
  final String boardId;

  /// Cells in full-grid coordinates.
  final GridRect cells;

  /// 0-based, row-major within the board.
  final int part;
  final int partsX;
  final int partsY;

  const PrintTile(this.boardId, this.cells, this.part, this.partsX, this.partsY);
}

int _partsFor(int pegs, double pitchMm, double available) {
  var parts = 1;
  while ((pegs / parts).ceil() * pitchMm > available) {
    parts++;
    if (parts > pegs) {
      throw ArgumentError('paper too small for pitch $pitchMm mm');
    }
  }
  return parts;
}

/// 1:1 pagination: each board on as few pages as fit the printable area
/// (paper − 2×margin, minus a header band for title and calibration ruler).
List<PrintTile> planPrint(BoardLayout layout, Paper paper,
    {double pitchMm = defaultPitchMm, double marginMm = 10, double headerMm = 20}) {
  final pegs = layout.type.pegs;
  final availW = paper.widthMm - 2 * marginMm;
  final availH = paper.heightMm - 2 * marginMm - headerMm;
  final stepX = (pegs / _partsFor(pegs, pitchMm, availW)).ceil();
  final stepY = (pegs / _partsFor(pegs, pitchMm, availH)).ceil();
  // Recount so a ceil-sized step never leaves an empty trailing part.
  final partsX = (pegs / stepX).ceil();
  final partsY = (pegs / stepY).ceil();

  final tiles = <PrintTile>[];
  for (final id in layout.boardIds) {
    final board = layout.rectOf(id);
    var part = 0;
    for (var py = 0; py < partsY; py++) {
      for (var px = 0; px < partsX; px++) {
        final x = px * stepX, y = py * stepY;
        tiles.add(PrintTile(
          id,
          GridRect(board.x + x, board.y + y,
              (pegs - x).clamp(0, stepX), (pegs - y).clamp(0, stepY)),
          part++,
          partsX,
          partsY,
        ));
      }
    }
  }
  return tiles;
}
