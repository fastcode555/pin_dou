import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/lab.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/cells.dart';
import 'package:pin_dou/core/imaging/outline.dart';

final palette = Palette.fromJson({
  'id': 'o',
  'name': 'O',
  'beadSize': 2.6,
  'colors': [
    {'code': 'L', 'hex': '#F0E0D0'}, // light, value 1
    {'code': 'D', 'hex': '#202020'}, // dark, value 2
    {'code': 'M', 'hex': '#808080'}, // mid, value 3
  ],
});

BeadGrid grid(int w, int h, List<int> cells) {
  final g = BeadGrid(w, h, 'o');
  g.cells.setAll(0, cells);
  return g;
}

void main() {
  test('outline marks cells next to empty with darkest used color', () {
    final cells = List.filled(25, 0);
    for (var y = 1; y <= 3; y++) {
      for (var x = 1; x <= 3; x++) {
        cells[y * 5 + x] = 1;
      }
    }
    cells[2 * 5 + 2] = 1;
    cells[1 * 5 + 1] = 2; // a dark cell is used somewhere
    final out = addOutline(grid(5, 5, cells), palette);
    for (var y = 1; y <= 3; y++) {
      for (var x = 1; x <= 3; x++) {
        final ring = !(x == 2 && y == 2);
        expect(out.at(x, y), ring ? 2 : 1, reason: '($x,$y)');
      }
    }
    expect(out.at(0, 0), 0);
  });

  test('outline ignores grid border', () {
    final g = grid(3, 3, List.filled(9, 1));
    expect(addOutline(g, palette).cells, g.cells);
  });

  test('outline explicit color', () {
    final g = grid(3, 1, [0, 1, 1]);
    expect(addOutline(g, palette, colorIndex: 2).cells, [0, 3, 1]);
  });

  test('outline of empty grid is empty', () {
    final g = grid(2, 2, [0, 0, 0, 0]);
    expect(addOutline(g, palette).cells, g.cells);
  });

  group('inkLines', () {
    final dark = rgbToLab(0x20, 0x20, 0x20), light = rgbToLab(0xF0, 0xE0, 0xD0);

    test('a dark line takes the darkest used color, empty cells stay empty', () {
      final g = grid(4, 1, [1, 3, 0, 1]);
      final cells = CellSamples(4, 1, [dark, light, null, light], Uint8List.fromList([1, 0, 1, 0]));
      expect(inkLines(g, g, cells, palette, inkLightness: 40).cells, [3, 3, 0, 1]);
    });

    test('a lighter line keeps its color from before cleanup', () {
      final cleaned = grid(3, 1, [1, 1, 1]), quantized = grid(3, 1, [1, 3, 1]);
      final cells = CellSamples(3, 1, [light, rgbToLab(0x80, 0x80, 0x80), light], Uint8List.fromList([0, 1, 0]));
      expect(inkLines(cleaned, quantized, cells, palette, inkLightness: 40).cells, [1, 3, 1]);
    });

    test('the given color wins over the darkest used one', () {
      final g = grid(2, 1, [1, 1]);
      final cells = CellSamples(2, 1, [dark, light], Uint8List.fromList([1, 0]));
      expect(inkLines(g, g, cells, palette, inkLightness: 40, colorIndex: 1).cells, [2, 1]);
    });
  });
}
