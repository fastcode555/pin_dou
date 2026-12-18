import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/raster.dart';

import 'test_images.dart';

void main() {
  final redBlue = img(2, 1, [red, blue]);

  test('contain letterboxes', () {
    final out =
        composeToWork(redBlue, const Composition(fit: FitMode.contain), 4, 4);
    expect(out.width, 4);
    expect(out.height, 4);
    for (var x = 0; x < 4; x++) {
      expect(px(out, x, 0)[3], 0);
      expect(px(out, x, 3)[3], 0);
    }
    expect(px(out, 0, 1), red);
    expect(px(out, 1, 1), red);
    expect(px(out, 2, 2), blue);
    expect(px(out, 3, 2), blue);
  });

  test('contain topLeft aligns to origin', () {
    final out = composeToWork(redBlue,
        const Composition(fit: FitMode.contain, align: GridAlign.topLeft), 4, 4);
    expect(px(out, 0, 0), red);
    expect(px(out, 0, 2)[3], 0);
  });

  test('cover with offset picks side', () {
    expect(
        px(composeToWork(redBlue, const Composition(offsetX: -1), 1, 1), 0, 0),
        red);
    expect(
        px(composeToWork(redBlue, const Composition(offsetX: 1), 1, 1), 0, 0),
        blue);
  });

  test('small source upscales crisply', () {
    final src = img(2, 2, [red, green, blue, white]);
    final out = composeToWork(src, const Composition(), 104, 104);
    expect(px(out, 0, 0), red);
    expect(px(out, 51, 51), red);
    expect(px(out, 103, 103), white);
    expect(px(out, 103, 0), green);
  });

  test('downscale averages source area', () {
    const c = [200, 100, 50, 255];
    const k = [0, 0, 0, 255];
    final out = composeToWork(img(2, 2, [k, c, k, c]), const Composition(), 1, 1);
    expect(px(out, 0, 0), [100, 50, 25, 255]);
  });

  test('extreme aspect ratio', () {
    final src = solid(100, 10, red);
    final contain =
        composeToWork(src, const Composition(fit: FitMode.contain), 52, 52);
    var transparentRows = 0;
    for (var y = 0; y < 52; y++) {
      var rowTransparent = true;
      for (var x = 0; x < 52; x++) {
        final p = px(contain, x, y);
        if (p[3] != 0) {
          rowTransparent = false;
          expect(p, red);
        }
      }
      if (rowTransparent) transparentRows++;
    }
    expect(transparentRows, greaterThanOrEqualTo(40));
    final cover = composeToWork(src, const Composition(), 52, 52);
    for (var i = 3; i < cover.pixels.length; i += 4) {
      expect(cover.pixels[i], 255);
    }
  });

  test('zoom is clamped to at least 0.2', () {
    final a = composeToWork(solid(10, 10, red), const Composition(zoom: 0.05), 50, 50);
    final b = composeToWork(solid(10, 10, red), const Composition(zoom: 0.2), 50, 50);
    expect(a.pixels, b.pixels);
  });

  test('zoom below 1 leaves the rest of the board transparent', () {
    final out = composeToWork(solid(10, 10, red), const Composition(zoom: 0.5), 40, 40);
    expect(px(out, 20, 20), red);
    expect(px(out, 2, 2)[3], 0);
    expect(px(out, 37, 37)[3], 0);
  });

  test('Composition equality', () {
    expect(const Composition(zoom: 2), const Composition(zoom: 2));
    expect(const Composition(zoom: 2) == const Composition(zoom: 3), isFalse);
  });

  test('applyAlphaMask', () {
    final src = img(3, 1, [red, red, red]);
    final out = applyAlphaMask(src, Uint8List.fromList([255, 0, 128]));
    expect(px(out, 0, 0)[3], 255);
    expect(px(out, 1, 0)[3], 0);
    expect(px(out, 2, 0)[3], closeTo(128, 1));
    expect(px(out, 2, 0).sublist(0, 3), [255, 0, 0]);
  });

  test('RgbaImage validates length', () {
    expect(() => RgbaImage(2, 2, Uint8List(15)), throwsArgumentError);
  });

  test('RgbaImage.blank is transparent', () {
    expect(RgbaImage.blank(2, 2).pixels.every((v) => v == 0), isTrue);
  });
}
