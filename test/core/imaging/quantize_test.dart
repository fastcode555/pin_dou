import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/lab.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/imaging/cells.dart';
import 'package:pin_dou/core/imaging/quantize.dart';

final palette = Palette.fromJson({
  'id': 'q',
  'name': 'Q',
  'beadSize': 2.6,
  'colors': [
    {'code': 'R', 'hex': '#FF0000'},
    {'code': 'G', 'hex': '#00FF00'},
    {'code': 'B', 'hex': '#0000FF'},
    {'code': 'K', 'hex': '#808080'},
  ],
});

Lab labOf(int i) => palette.colors[i].lab;

void main() {
  test('exact palette colors survive', () {
    final cells = CellSamples(4, 1, [labOf(0), labOf(1), labOf(2), null]);
    final g = quantize(cells, palette, colorCount: 8);
    expect(g.width, 4);
    expect(g.height, 1);
    expect(g.paletteId, 'q');
    expect(g.cells, [1, 2, 3, 0]);
  });

  test('colorCount limits distinct colors', () {
    final cells = CellSamples(16, 1, [
      for (var i = 0; i < 4; i++) ...List.filled(4, labOf(i)),
    ]);
    expect(quantize(cells, palette, colorCount: 2).usedIndices.length,
        lessThanOrEqualTo(2));
  });

  test('allowed restricts output', () {
    final cells = CellSamples(3, 1, [labOf(0), labOf(1), labOf(2)]);
    final g = quantize(cells, palette, colorCount: 8, allowed: [3]);
    expect(g.cells, [4, 4, 4]);
  });

  test('all empty input gives empty grid', () {
    final g = quantize(CellSamples(3, 2, List.filled(6, null)), palette, colorCount: 8);
    expect(g.filledCount, 0);
  });

  test('dither is deterministic and uses only chosen colors', () {
    final cells = CellSamples(8, 8, [
      for (var y = 0; y < 8; y++)
        for (var x = 0; x < 8; x++) rgbToLab(x * 36, x * 36, x * 36),
    ]);
    final plain = quantize(cells, palette, colorCount: 2);
    final d1 = quantize(cells, palette, colorCount: 2, dither: true);
    final d2 = quantize(cells, palette, colorCount: 2, dither: true);
    expect(d1.cells, d2.cells);
    expect(plain.usedIndices.containsAll(d1.usedIndices), isTrue);
  });

  test('dither keeps empty cells empty', () {
    final cells = CellSamples(3, 1, [labOf(0), null, labOf(1)]);
    expect(quantize(cells, palette, colorCount: 4, dither: true).at(1, 0), 0);
  });
}
