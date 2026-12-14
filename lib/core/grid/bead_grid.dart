import 'dart:typed_data';

class GridRect {
  final int x;
  final int y;
  final int width;
  final int height;

  const GridRect(this.x, this.y, this.width, this.height);

  @override
  bool operator ==(Object other) =>
      other is GridRect &&
      other.x == x &&
      other.y == y &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(x, y, width, height);

  @override
  String toString() => 'GridRect($x, $y, $width, $height)';
}

/// A bead pattern. Cell value 0 = empty, n = palette `colors[n - 1]`.
class BeadGrid {
  final int width;
  final int height;
  final String paletteId;
  final Uint16List cells;

  BeadGrid(this.width, this.height, this.paletteId)
      : cells = Uint16List(width * height);

  BeadGrid._(this.width, this.height, this.paletteId, this.cells);

  int _index(int x, int y) {
    RangeError.checkValueInInterval(x, 0, width - 1, 'x');
    RangeError.checkValueInInterval(y, 0, height - 1, 'y');
    return y * width + x;
  }

  int at(int x, int y) => cells[_index(x, y)];

  void set(int x, int y, int value) => cells[_index(x, y)] = value;

  /// Bead count per palette index (cell value − 1), excluding empty cells.
  Map<int, int> counts([GridRect? rect]) {
    final r = rect ?? GridRect(0, 0, width, height);
    final result = <int, int>{};
    for (var y = r.y; y < r.y + r.height; y++) {
      for (var x = r.x; x < r.x + r.width; x++) {
        final v = at(x, y);
        if (v != 0) result[v - 1] = (result[v - 1] ?? 0) + 1;
      }
    }
    return result;
  }

  int get filledCount => cells.where((v) => v != 0).length;

  Set<int> get usedIndices => {for (final v in cells) if (v != 0) v - 1};

  BeadGrid copy() => BeadGrid._(width, height, paletteId, Uint16List.fromList(cells));

  BeadGrid mirrored() {
    final m = BeadGrid(width, height, paletteId);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        m.cells[y * width + (width - 1 - x)] = cells[y * width + x];
      }
    }
    return m;
  }
}
