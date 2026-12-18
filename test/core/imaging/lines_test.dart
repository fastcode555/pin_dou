import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/lines.dart';
import 'package:pin_dou/core/imaging/raster.dart';

import 'test_images.dart';

const black = [0, 0, 0, 255];
const clear = [0, 0, 0, 0];

/// 16x16 white with a [color] vertical line [width] px wide starting at x = 6.
RgbaImage vline(List<int> color, {int width = 1}) => img(16, 16, [
      for (var y = 0; y < 16; y++)
        for (var x = 0; x < 16; x++) x >= 6 && x < 6 + width ? color : white,
    ]);

int at(List<int> mask, int x, int y, [int w = 16]) => mask[y * w + x];

void main() {
  test('a thin dark line is marked, the white around it is not', () {
    final m = darkLineMask(vline(black), radius: 2, strength: 50);
    expect(at(m, 6, 8), 1);
    expect(at(m, 5, 8), 0);
    expect(at(m, 7, 8), 0);
    expect(at(m, 0, 0), 0);
  });

  test('the inside of a large dark area is not a line', () {
    final m = darkLineMask(vline(black, width: 8), radius: 2, strength: 50);
    expect(at(m, 9, 8), 0);
  });

  test('a faint line is marked only at high strength', () {
    const grey = [215, 215, 215, 255]; // 40 darker than white
    expect(at(darkLineMask(vline(grey), radius: 2, strength: 0), 6, 8), 0);
    expect(at(darkLineMask(vline(grey), radius: 2, strength: 100), 6, 8), 1);
  });

  test('transparent pixels are never lines', () {
    final m = darkLineMask(vline(clear), radius: 2, strength: 100);
    expect(m.every((v) => v == 0), isTrue);
  });

  test('strength thresholds', () {
    expect(lineContrast(0), 70);
    expect(lineContrast(50), 45);
    expect(lineContrast(100), 20);
    expect(lineCoverage(0), 0.4);
    expect(lineCoverage(50), 0.25); // a 1-px line in a 4-px cell
    expect(lineCoverage(100), 0.1);
    expect(inkLightness(0), 25);
    expect(inkLightness(50), 40);
    expect(inkLightness(100), 55);
  });
}
