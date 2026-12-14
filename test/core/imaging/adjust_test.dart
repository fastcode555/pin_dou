import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/adjust.dart';

import 'test_images.dart';

void main() {
  test('adjust zero is identity', () {
    final src = synthetic(8, 8);
    expect(adjustColors(src).pixels, src.pixels);
  });

  test('saturation -100 makes gray', () {
    final out = adjustColors(img(1, 1, [
      [200, 50, 50, 255]
    ]), saturation: -100);
    final p = px(out, 0, 0);
    expect(p[0], p[1]);
    expect(p[1], p[2]);
  });

  test('brightness +100 lifts by 128', () {
    final p = px(
        adjustColors(img(1, 1, [
          [100, 100, 100, 255]
        ]), brightness: 100),
        0,
        0);
    for (var c = 0; c < 3; c++) {
      expect(p[c], closeTo(228, 1));
    }
  });

  test('contrast spreads values around 128', () {
    final p = px(
        adjustColors(img(2, 1, [
          [100, 100, 100, 255],
          [160, 160, 160, 255]
        ]), contrast: 50),
        0,
        0);
    expect(p[0], lessThan(100));
  });

  test('out of range parameters are clamped', () {
    final src = synthetic(4, 4);
    expect(adjustColors(src, saturation: 500).pixels,
        adjustColors(src, saturation: 100).pixels);
  });

  test('adjust keeps alpha', () {
    final out = adjustColors(img(1, 1, [
      [10, 20, 30, 77]
    ]), contrast: 40, saturation: 20, brightness: -30);
    expect(px(out, 0, 0)[3], 77);
  });
}
