import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/lab.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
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
  salienceTests();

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

void salienceTests() {
  final mard = Palette.fromJson(jsonDecode(File('assets/palettes/mard-221.json').readAsStringSync()));
  final white = rgbToLab(255, 255, 255);

  /// Like a photo of a brown animal: 3000 cells of browns and greys with a
  /// wide spread (fixed seed), then [whites] white cells (catchlights).
  CellSamples furWith(int whites, {int seed = 1}) {
    final rnd = Random(seed);
    final labs = <Lab?>[
      for (var i = 0; i < 3000; i++)
        () {
          final base = rnd.nextInt(200);
          return rgbToLab((base + rnd.nextInt(56)).clamp(0, 255), (base * 0.8 + rnd.nextInt(40)).round(),
              (base * 0.6 + rnd.nextInt(30)).round());
        }(),
      for (var i = 0; i < whites; i++) white,
    ];
    return CellSamples(labs.length, 1, labs);
  }

  bool keepsWhite(BeadGrid g) => deltaE76Sq(mard.colors[g.cells.last - 1].lab, white) < 15 * 15;

  test('a few catchlights keep their white', () {
    for (final count in [8, 16, 20, 28]) {
      expect(keepsWhite(quantize(furWith(4), mard, colorCount: count)), isTrue, reason: '$count colors');
    }
  });

  test('the color count is still the limit', () {
    for (final count in [8, 16, 20]) {
      expect(quantize(furWith(4), mard, colorCount: count).usedIndices.length, lessThanOrEqualTo(count));
    }
  });

  test('below 8 colors nothing is reserved', () {
    // Two colors must cover the fur; a white for 4 cells would waste one.
    expect(keepsWhite(quantize(furWith(4), mard, colorCount: 2)), isFalse);
  });
}
