import 'dart:convert';
import 'dart:typed_data';

import '../grid/bead_grid.dart';
import 'board_layout.dart';

/// Which pegs of each board are marked as placed while beading.
///
/// One bit per peg, in the board's row-major order (`local = y * pegs + x`).
class BoardProgress {
  final BoardLayout layout;
  final Map<String, Uint8List> _bits = {};
  late final Set<String> _ids = layout.boardIds.toSet();

  BoardProgress(this.layout);

  /// Reads [toJson]'s output. Anything unreadable — bad JSON, an unknown
  /// board, data of the wrong length — is dropped rather than trusted.
  factory BoardProgress.fromJson(String json, BoardLayout layout) {
    final p = BoardProgress(layout);
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      return p;
    }
    if (decoded is! Map) return p;
    final pegs = layout.type.pegs * layout.type.pegs;
    for (final MapEntry(:key, :value) in decoded.entries) {
      if (key is! String || !p._ids.contains(key) || value is! String) continue;
      final Uint8List bytes;
      try {
        bytes = base64Decode(value);
      } on FormatException {
        continue;
      }
      if (bytes.length != _byteLength(pegs)) continue;
      // Bits past the last peg mean nothing.
      if (pegs & 7 != 0) bytes[bytes.length - 1] &= (1 << (pegs & 7)) - 1;
      p._bits[key] = bytes;
    }
    return p;
  }

  static int _byteLength(int pegs) => (pegs + 7) >> 3;

  int get _pegs => layout.type.pegs * layout.type.pegs;

  /// Boards with at least one mark only, as base64 bitmaps.
  String toJson() => jsonEncode({
        for (final MapEntry(:key, :value) in _bits.entries)
          if (value.any((b) => b != 0)) key: base64Encode(value),
      });

  bool isPlaced(String board, int local) {
    final bits = _bits[board];
    return bits != null && bits[local >> 3] & (1 << (local & 7)) != 0;
  }

  /// [board]'s marks as a comparable value: equal keys mean equal marks.
  String boardKey(String board) {
    final bits = _bits[board];
    return bits == null || bits.every((b) => b == 0) ? '' : base64Encode(bits);
  }

  void setPlaced(String board, int local, bool placed) {
    if (!_ids.contains(board)) throw ArgumentError.value(board, 'board', 'unknown board');
    RangeError.checkValueInInterval(local, 0, _pegs - 1, 'local');
    final bits = _bits.putIfAbsent(board, () => Uint8List(_byteLength(_pegs)));
    if (placed) {
      bits[local >> 3] |= 1 << (local & 7);
    } else {
      bits[local >> 3] &= ~(1 << (local & 7));
    }
  }

  bool get isEmpty => _bits.values.every((bits) => bits.every((b) => b == 0));

  BoardProgress copy() {
    final c = BoardProgress(layout);
    for (final MapEntry(:key, :value) in _bits.entries) {
      c._bits[key] = Uint8List.fromList(value);
    }
    return c;
  }

  /// Unmarks the pegs under grid cells (`y * gridWidth + x`), e.g. after
  /// they were edited: a changed bead is no longer the one that was placed.
  void clearGridCells(Iterable<int> gridIndices) {
    final pegs = layout.type.pegs, w = layout.gridWidth;
    for (final i in gridIndices) {
      final x = i % w, y = i ~/ w;
      final bits = _bits[boardId(y ~/ pegs, x ~/ pegs)];
      if (bits == null) continue;
      final local = (y % pegs) * pegs + x % pegs;
      bits[local >> 3] &= ~(1 << (local & 7));
    }
  }
}

/// Beads placed out of the beads there are; empty cells count for neither.
typedef Tally = ({int placed, int total});

Tally boardTally(BeadGrid g, BoardProgress p, String board) {
  final r = p.layout.rectOf(board);
  var placed = 0, total = 0;
  for (var y = 0; y < r.height; y++) {
    final row = (r.y + y) * g.width + r.x;
    for (var x = 0; x < r.width; x++) {
      if (g.cells[row + x] == 0) continue;
      total++;
      if (p.isPlaced(board, y * r.width + x)) placed++;
    }
  }
  return (placed: placed, total: total);
}

Tally projectTally(BeadGrid g, BoardProgress p) {
  var placed = 0, total = 0;
  for (final id in p.layout.boardIds) {
    final t = boardTally(g, p, id);
    placed += t.placed;
    total += t.total;
  }
  return (placed: placed, total: total);
}

/// Whole percent placed, rounded down; a board with no beads is done.
int percentOf(Tally t) => t.total == 0 ? 100 : t.placed * 100 ~/ t.total;
