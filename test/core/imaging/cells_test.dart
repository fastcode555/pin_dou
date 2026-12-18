import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/lab.dart';
import 'package:pin_dou/core/imaging/cells.dart';

import 'test_images.dart';

void main() {
  const clear = [0, 0, 0, 0];

  test('sampleCells averages and marks empty', () {
    // 4x2 work image, grid 2x1 (k = 2).
    final work = img(4, 2, [red, red, red, clear, red, red, clear, clear]);
    final cells = sampleCells(work, 2, 1);
    expect(cells.width, 2);
    expect(cells.height, 1);
    final left = cells.labs[0]!;
    final ref = rgbToLab(255, 0, 0);
    expect(deltaE76Sq(left, ref), lessThan(1e-6));
    expect(cells.labs[1], isNull); // 1 opaque of 4
  });

  test('exactly half opaque is not empty', () {
    final work = img(2, 2, [red, clear, red, clear]);
    expect(sampleCells(work, 1, 1).labs[0], isNotNull);
  });

  test('sampleCells rejects non-integer scale', () {
    expect(() => sampleCells(solid(5, 2, red), 2, 1), throwsArgumentError);
    expect(() => sampleCells(solid(4, 3, red), 2, 1), throwsArgumentError);
  });

  group('majority', () {
    const black = [0, 0, 0, 255];
    // One 4x4 cell: 12 white pixels, 4 black.
    final mostlyWhite = img(4, 4, [for (var i = 0; i < 16; i++) i < 4 ? black : white]);

    test('off: the cell is the grey mean', () {
      expect(sampleCells(mostlyWhite, 1, 1).labs[0]!.l, inInclusiveRange(40, 90));
    });

    test('on: the cell takes the larger group', () {
      final lab = sampleCells(mostlyWhite, 1, 1, majority: true).labs[0]!;
      expect(deltaE76Sq(lab, rgbToLab(255, 255, 255)), lessThan(1));
    });

    test('on: a tie takes the darker group', () {
      final half = img(2, 2, [white, white, black, black]);
      expect(sampleCells(half, 1, 1, majority: true).labs[0]!.l, lessThan(1));
    });

    test('on: a cell with close colors keeps the mean', () {
      const a = [200, 100, 100, 255], b = [210, 100, 100, 255];
      final near = img(2, 2, [a, a, a, b]);
      final mean = sampleCells(near, 1, 1).labs[0]!;
      expect(deltaE76Sq(sampleCells(near, 1, 1, majority: true).labs[0]!, mean), lessThan(1e-9));
    });
  });

  group('line cells', () {
    const black = [0, 0, 0, 255];
    // 8x4 work, grid 2x1 (k = 4): the left cell has a 1-px black column.
    final work = img(8, 4, [
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 8; x++) x == 1 ? black : white,
    ]);
    final mask = Uint8List(32);
    for (var y = 0; y < 4; y++) {
      mask[y * 8 + 1] = 1;
    }

    test('a cell whose line share reaches the coverage is a line cell colored by its line pixels', () {
      final c = sampleCells(work, 2, 1, lineMask: mask, lineCoverage: 0.25);
      expect(c.lines, [1, 0]);
      expect(c.labs[0]!.l, lessThan(1));
    });

    test('below the coverage the cell is not a line cell', () {
      final c = sampleCells(work, 2, 1, lineMask: mask, lineCoverage: 0.3);
      expect(c.lines, [0, 0]);
      expect(c.labs[0]!.l, greaterThan(50));
    });

    test('without a mask there are no line cells', () {
      expect(sampleCells(work, 2, 1).lines, isNull);
    });
  });
}
