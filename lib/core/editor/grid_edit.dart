import 'dart:typed_data';

import '../grid/bead_grid.dart';

int _lastSerial = 0;

/// One undoable change to a [BeadGrid]: the cells it touched with their values
/// before and after. Each index appears once.
class GridEdit {
  /// Increases with every edit made, empty ones included.
  final int serial;

  /// Grid indices (`y * width + x`).
  final Int32List indices;
  final Uint16List before;
  final Uint16List after;

  GridEdit._(this.indices, this.before, this.after) : serial = ++_lastSerial;

  GridEdit._empty() : this._(Int32List(0), Uint16List(0), Uint16List(0));

  bool get isEmpty => indices.isEmpty;

  void applyTo(BeadGrid g) {
    for (var k = 0; k < indices.length; k++) {
      g.cells[indices[k]] = after[k];
    }
  }

  void revertOn(BeadGrid g) {
    for (var k = indices.length - 1; k >= 0; k--) {
      g.cells[indices[k]] = before[k];
    }
  }
}

/// Changes a grid cell by cell (e.g. along a brush stroke) while recording
/// what each touched cell held first.
class GridEditBuilder {
  final BeadGrid grid;

  /// Grid index → value before this edit, in the order cells were touched.
  final _before = <int, int>{};

  GridEditBuilder(this.grid);

  /// Sets the cell at ([x], [y]); cells outside the grid are ignored.
  void set(int x, int y, int value) {
    if (x < 0 || y < 0 || x >= grid.width || y >= grid.height) return;
    final i = y * grid.width + x;
    final old = grid.cells[i];
    if (old == value) return;
    _before.putIfAbsent(i, () => old);
    grid.cells[i] = value;
  }

  /// Grid index → current value of every cell touched so far.
  Map<int, int> get pending => {for (final i in _before.keys) i: grid.cells[i]};

  /// Whether no cell differs from its value before the edit.
  bool get isEmpty => _before.entries.every((e) => grid.cells[e.key] == e.value);

  /// The net change so far; cells set back to their old value are left out.
  GridEdit build() {
    final changed = [
      for (final e in _before.entries)
        if (grid.cells[e.key] != e.value) e.key,
    ];
    final before = Uint16List(changed.length), after = Uint16List(changed.length);
    for (var k = 0; k < changed.length; k++) {
      before[k] = _before[changed[k]]!;
      after[k] = grid.cells[changed[k]];
    }
    return GridEdit._(Int32List.fromList(changed), before, after);
  }

  /// Puts every touched cell back and forgets them.
  void revert() {
    for (final e in _before.entries) {
      grid.cells[e.key] = e.value;
    }
    _before.clear();
  }
}

/// Cells on the line from ([x0], [y0]) to ([x1], [y1]), both ends included
/// (Bresenham), so a fast stroke leaves no gaps.
List<({int x, int y})> lineCells(int x0, int y0, int x1, int y1) {
  final out = <({int x, int y})>[];
  final dx = (x1 - x0).abs(), dy = -(y1 - y0).abs();
  final sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
  var err = dx + dy;
  var x = x0, y = y0;
  while (true) {
    out.add((x: x, y: y));
    if (x == x1 && y == y1) return out;
    final e2 = 2 * err;
    if (e2 >= dy) {
      err += dy;
      x += sx;
    }
    if (e2 <= dx) {
      err += dx;
      y += sy;
    }
  }
}

/// Sets the 4-connected region of ([x], [y])'s value to [value], in place.
/// Iterative, so a whole 312×312 grid fills without deep recursion.
GridEdit floodFill(BeadGrid g, int x, int y, int value) {
  if (x < 0 || y < 0 || x >= g.width || y >= g.height) return GridEdit._empty();
  final w = g.width, h = g.height, cells = g.cells;
  final start = y * w + x;
  final target = cells[start];
  if (target == value) return GridEdit._empty();
  // Each cell is pushed at most once: marked when pushed.
  final stack = Int32List(w * h), seen = Uint8List(w * h), region = Int32List(w * h);
  var top = 0, count = 0;
  void visit(int i) {
    if (seen[i] == 0 && cells[i] == target) {
      seen[i] = 1;
      stack[top++] = i;
    }
  }

  visit(start);
  while (top > 0) {
    final i = stack[--top];
    region[count++] = i;
    final cx = i % w;
    if (cx > 0) visit(i - 1);
    if (cx < w - 1) visit(i + 1);
    if (i >= w) visit(i - w);
    if (i + w < w * h) visit(i + w);
  }
  final indices = Int32List.fromList(Int32List.sublistView(region, 0, count));
  for (final i in indices) {
    cells[i] = value;
  }
  return GridEdit._(
    indices,
    Uint16List(count)..fillRange(0, count, target),
    Uint16List(count)..fillRange(0, count, value),
  );
}

/// Sets every cell holding [from] to [to], in place.
GridEdit replaceColor(BeadGrid g, {required int from, required int to}) {
  if (from == to) return GridEdit._empty();
  final cells = g.cells;
  final changed = <int>[
    for (var i = 0; i < cells.length; i++)
      if (cells[i] == from) i,
  ];
  for (final i in changed) {
    cells[i] = to;
  }
  final n = changed.length;
  return GridEdit._(
    Int32List.fromList(changed),
    Uint16List(n)..fillRange(0, n, from),
    Uint16List(n)..fillRange(0, n, to),
  );
}
