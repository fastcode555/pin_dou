import '../grid/bead_grid.dart';
import 'board_layout.dart';
import 'print_plan.dart';

/// Blank border on every side of a printed page.
const double printMarginMm = 10;

/// Band at the top of a page for the title, the print hint and the 10 cm ruler.
const double printHeaderMm = 20;

/// One printed page: a whole board, or one part of a board that does not fit
/// the paper, described as it comes out of the printer.
///
/// Columns and rows count from the page's top-left cell. With [mirrored] the
/// board is printed flipped left to right, so column 0 of a whole board is
/// the board's last column.
class PrintSheet {
  final String board;

  /// 0-based, left to right then top to bottom, as printed.
  final int part;
  final int partsX;
  final int partsY;

  /// Cells on this page.
  final int columns;
  final int rows;

  /// Where this page's first cell sits on the printed board.
  final int boardColumn;
  final int boardRow;

  /// The grid's top-left corner, from the paper's top-left corner.
  final double leftMm;
  final double topMm;

  /// Edge of one cell: the peg pitch, so the print is 1:1.
  final double cellMm;
  final bool mirrored;

  final int _sourceX0;
  final int _sourceY0;

  const PrintSheet._({
    required this.board,
    required this.part,
    required this.partsX,
    required this.partsY,
    required this.columns,
    required this.rows,
    required this.boardColumn,
    required this.boardRow,
    required this.leftMm,
    required this.topMm,
    required this.cellMm,
    required this.mirrored,
    required int sourceX0,
    required int sourceY0,
  })  : _sourceX0 = sourceX0,
        _sourceY0 = sourceY0;

  /// Full-grid x of the cell printed in [column].
  int sourceX(int column) => mirrored ? _sourceX0 - column : _sourceX0 + column;

  /// Full-grid y of the cell printed in [row].
  int sourceY(int row) => _sourceY0 + row;

  /// Whether the vertical line before [column] (0..[columns]) is a 13-cell
  /// line; board edges count. Boards are 52, 78 or 104 pegs, all multiples
  /// of 13, so the lines fall on the same pegs mirrored or not.
  bool boldColumnLine(int column) => (boardColumn + column) % 13 == 0;

  bool boldRowLine(int row) => (boardRow + row) % 13 == 0;

  int get _partX => part % partsX;
  int get _partY => part ~/ partsX;

  /// This page continues on another one past that edge.
  bool get joinsLeft => _partX > 0;
  bool get joinsRight => _partX < partsX - 1;
  bool get joinsAbove => _partY > 0;
  bool get joinsBelow => _partY < partsY - 1;

  /// `A1` for a board on one page, `A1-1`, `A1-2`… for its parts.
  String get label => partsX * partsY == 1 ? board : partLabel(part);

  /// Label of another part of the same board, e.g. the page past a join.
  String partLabel(int part) => '$board-${part + 1}';
}

/// 1:1 pages for every board not in [skip], at [pitchMm] per cell. Boards
/// split over pages as [planPrint] decides; each grid is centred across the
/// paper below the header band.
List<PrintSheet> planSheets(BoardLayout layout, Paper paper,
    {required double pitchMm, bool mirrored = false, Set<String> skip = const {}}) {
  final pegs = layout.type.pegs;
  final available = paper.widthMm - 2 * printMarginMm;
  return [
    for (final tile in planPrint(layout, paper, pitchMm: pitchMm, marginMm: printMarginMm, headerMm: printHeaderMm))
      if (!skip.contains(tile.boardId)) _sheet(layout.rectOf(tile.boardId), tile, pegs, available, pitchMm, mirrored),
  ];
}

PrintSheet _sheet(GridRect board, PrintTile tile, int pegs, double available, double pitchMm, bool mirrored) {
  // The printed board is split exactly like the board itself; mirroring only
  // changes which board column lands in each printed column.
  final localX = tile.cells.x - board.x, localY = tile.cells.y - board.y;
  return PrintSheet._(
    board: tile.boardId,
    part: tile.part,
    partsX: tile.partsX,
    partsY: tile.partsY,
    columns: tile.cells.width,
    rows: tile.cells.height,
    boardColumn: localX,
    boardRow: localY,
    leftMm: printMarginMm + (available - tile.cells.width * pitchMm) / 2,
    topMm: printMarginMm + printHeaderMm,
    cellMm: pitchMm,
    mirrored: mirrored,
    sourceX0: mirrored ? board.x + pegs - 1 - localX : board.x + localX,
    sourceY0: board.y + localY,
  );
}

/// Boards without a single bead.
Set<String> emptyBoards(BeadGrid g, BoardLayout layout) => {
      for (final id in layout.boardIds)
        if (_isEmpty(g, layout.rectOf(id))) id,
    };

bool _isEmpty(BeadGrid g, GridRect r) {
  for (var y = r.y; y < r.y + r.height; y++) {
    final row = y * g.width;
    for (var x = r.x; x < r.x + r.width; x++) {
      if (g.cells[row + x] != 0) return false;
    }
  }
  return true;
}
