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
}
