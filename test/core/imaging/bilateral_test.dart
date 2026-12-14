import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/bilateral.dart';
import 'package:pin_dou/core/imaging/raster.dart';

import 'test_images.dart';

double stddevOfRed(RgbaImage im) {
  final v = [for (var i = 0; i < im.pixels.length; i += 4) im.pixels[i]];
  final mean = v.reduce((a, b) => a + b) / v.length;
  return sqrt(v.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) /
      v.length);
}

void main() {
  test('bilateral off is identity', () {
    final src = synthetic(8, 8);
    expect(bilateralFilter(src, Smoothing.off).pixels, src.pixels);
  });

  test('bilateral preserves hard edge', () {
    final pixels = <List<int>>[
      for (var y = 0; y < 16; y++)
        for (var x = 0; x < 16; x++) x < 8 ? [0, 0, 0, 255] : white,
    ];
    final src = img(16, 16, pixels);
    final out = bilateralFilter(src, Smoothing.medium);
    for (var i = 0; i < src.pixels.length; i++) {
      expect((out.pixels[i] - src.pixels[i]).abs(), lessThanOrEqualTo(10));
    }
  });

  test('bilateral reduces noise', () {
    final rnd = Random(3);
    final data = Uint8List(32 * 32 * 4);
    for (var i = 0; i < 32 * 32; i++) {
      final v = 128 + rnd.nextInt(21) - 10;
      data.setAll(i * 4, [v, v, v, 255]);
    }
    final src = RgbaImage(32, 32, data);
    final out = bilateralFilter(src, Smoothing.medium);
    expect(stddevOfRed(out), lessThan(stddevOfRed(src) * 0.6));
  });

  test('bilateral ignores transparent pixels', () {
    final pixels = <List<int>>[
      for (var i = 0; i < 9; i++) i == 4 ? red : [0, 0, 0, 0],
    ];
    final out = bilateralFilter(img(3, 3, pixels), Smoothing.strong);
    final c = px(out, 1, 1);
    expect(c[0], closeTo(255, 2));
    expect(c[1], closeTo(0, 2));
    expect(px(out, 0, 0), [0, 0, 0, 0]);
  });
}
