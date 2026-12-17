import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/cleanup.dart';

BeadGrid grid(int w, int h, List<int> cells) {
  final g = BeadGrid(w, h, 't');
  g.cells.setAll(0, cells);
  return g;
}

void main() {
  contrastTests();

  test('single orphan merges into surrounding color', () {
    final g = grid(3, 3, [2, 2, 2, 2, 1, 2, 2, 2, 2]);
    expect(removeOrphans(g, 2).cells, List.filled(9, 2));
    expect(g.at(1, 1), 1, reason: 'input must not be modified');
  });

  test('component at threshold survives', () {
    final g = grid(4, 3, [2, 2, 2, 2, 2, 1, 1, 2, 2, 2, 2, 2]);
    expect(removeOrphans(g, 2).cells, g.cells);
    expect(removeOrphans(g, 3).cells, List.filled(12, 2));
  });

  test('orphan surrounded by empty stays', () {
    final g = grid(3, 3, [0, 0, 0, 0, 1, 0, 0, 0, 0]);
    expect(removeOrphans(g, 2).cells, g.cells);
  });

  test('tie picks smaller value', () {
    // Center 5 touches two 2-cell blocks of value 2 and two of value 3.
    final g = grid(5, 5, [
      0, 0, 2, 0, 0, //
      0, 0, 2, 0, 0, //
      3, 3, 5, 3, 3, //
      0, 0, 2, 0, 0, //
      0, 0, 2, 0, 0, //
    ]);
    expect(removeOrphans(g, 2).at(2, 2), 2);
  });

  test('threshold 1 is no-op', () {
    final g = grid(3, 3, [2, 2, 2, 2, 1, 2, 2, 2, 2]);
    expect(removeOrphans(g, 1).cells, g.cells);
  });

  test('adjacent orphans of different colors both merge into the field', () {
    final g = grid(4, 3, [3, 3, 3, 3, 3, 1, 2, 3, 3, 3, 3, 3]);
    expect(removeOrphans(g, 2).cells, List.filled(12, 3));
  });

  test('checkerboard is cleaned, not inverted', () {
    final g = grid(4, 4, [
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 4; x++) (x + y).isEven ? 1 : 2,
    ]);
    final out = removeOrphans(g, 2);
    // No single-cell components may remain.
    for (var y = 0; y < 4; y++) {
      for (var x = 0; x < 4; x++) {
        final v = out.at(x, y);
        final same = [
          if (x > 0) out.at(x - 1, y),
          if (x < 3) out.at(x + 1, y),
          if (y > 0) out.at(x, y - 1),
          if (y < 3) out.at(x, y + 1),
        ].any((n) => n == v);
        expect(same, isTrue, reason: 'orphan left at ($x,$y)');
      }
    }
  });
}

void contrastTests() {
  final palette = Palette('c', 'C', 2.6, [
    PaletteColor('W', 'white', 0xFFFFFFFF),
    PaletteColor('K', 'black', 0xFF101010),
    PaletteColor('D', 'dark brown', 0xFF3A2A20),
    PaletteColor('Y', 'yellow', 0xFFF0C020),
  ]);

  test('a highlight that stands out from every neighbour stays', () {
    // A white catchlight in a black pupil.
    final g = grid(3, 3, [2, 2, 2, 2, 1, 2, 2, 2, 2]);
    expect(removeOrphans(g, 2, palette: palette).at(1, 1), 1);
  });

  test('a speck close to its field still merges', () {
    // Dark brown in black: noise, not a feature.
    final g = grid(3, 3, [2, 2, 2, 2, 3, 2, 2, 2, 2]);
    expect(removeOrphans(g, 2, palette: palette).cells, List.filled(9, 2));
  });

  test('a speck close to any one neighbour merges into the field', () {
    // Dark brown between black (close) and yellow (far).
    final g = grid(5, 1, [2, 2, 3, 4, 4]);
    expect(removeOrphans(g, 2, palette: palette).at(2, 0), 2);
  });
}
