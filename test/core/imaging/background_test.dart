import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/background.dart';
import 'package:pin_dou/core/imaging/raster.dart';

const white = 0xFFFFFFFF, red = 0xFFD02020;

/// [w]×[h] image from a color function (ARGB, alpha included).
RgbaImage image(int w, int h, int Function(int x, int y) argbAt) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = argbAt(x, y), i = (y * w + x) * 4;
      px[i] = (c >> 16) & 0xFF;
      px[i + 1] = (c >> 8) & 0xFF;
      px[i + 2] = c & 0xFF;
      px[i + 3] = (c >> 24) & 0xFF;
    }
  }
  return RgbaImage(w, h, px);
}

bool inSquare(int x, int y) => x >= 6 && x < 14 && y >= 6 && y < 14;

/// 20×20 white with an 8×8 red square at (6,6).
RgbaImage redSquare() => image(20, 20, (x, y) => inSquare(x, y) ? red : white);

/// Like [redSquare] with a 2×2 white hole in the middle of the square.
RgbaImage holedSquare() =>
    image(20, 20, (x, y) => inSquare(x, y) && !(x >= 9 && x < 11 && y >= 9 && y < 11) ? red : white);

int at(Uint8List mask, int x, int y, [int w = 20]) => mask[y * w + x];

void main() {
  test('guessBackground picks the border color', () {
    expect(guessBackground(redSquare()), white);
  });

  test('solid background removal keeps the subject', () {
    final img = redSquare();
    final mask = removeSolidBackground(img, fullMask(20, 20), tolerance: 10);
    expect(at(mask, 0, 0), 0);
    expect(at(mask, 19, 19), 0);
    expect(at(mask, 5, 10), 0);
    expect(at(mask, 6, 6), 255);
    expect(at(mask, 13, 13), 255);
  });

  test('removal does not cross the subject', () {
    final mask = removeSolidBackground(holedSquare(), fullMask(20, 20), tolerance: 10);
    expect(at(mask, 0, 0), 0);
    expect(at(mask, 9, 9), 255);
    expect(at(mask, 10, 10), 255);
  });

  test('tolerance admits near colors', () {
    // Background: white, with a near white 8 away per channel on every third diagonal.
    final img = image(20, 20, (x, y) => inSquare(x, y) ? red : ((x + y) % 3 == 1 ? 0xFFF7F7F7 : white));
    final loose = removeSolidBackground(img, fullMask(20, 20), tolerance: 5);
    expect(at(loose, 0, 0), 0);
    expect(at(loose, 1, 0), 0);
    final exact = removeSolidBackground(img, fullMask(20, 20), tolerance: 0);
    expect(at(exact, 0, 0), 0, reason: 'the border color itself');
    expect(at(exact, 1, 0), 255, reason: 'a different color at tolerance 0');
    expect(at(exact, 10, 10), 255);
  });

  test('the wand removes only the tapped region', () {
    final img = holedSquare();
    final mask = removeRegionAt(img, fullMask(20, 20), 9, 9, tolerance: 10);
    expect(at(mask, 9, 9), 0);
    expect(at(mask, 10, 10), 0);
    expect(at(mask, 0, 0), 255);
    expect(at(mask, 6, 6), 255);
  });

  test('a transparent frame is background but does not pick the color', () {
    // Sticker-like: a 2-pixel transparent frame around a white field.
    final img = image(20, 20, (x, y) {
      if (x < 2 || y < 2 || x >= 18 || y >= 18) return 0x00000000;
      return inSquare(x, y) ? red : white;
    });
    expect(guessBackground(img), isNull);
    final mask = removeSolidBackground(img, fullMask(20, 20), tolerance: 10);
    expect(at(mask, 0, 0), 0);
    expect(at(mask, 3, 3), 255, reason: 'opaque white next to transparency may be the subject');
    expect(at(mask, 10, 10), 255);
  });

  test('a sticker whose subject touches the edge keeps it', () {
    // Transparent, with a white body outlined in black running from the left edge to the right edge:
    // the only opaque border pixels belong to the subject.
    const black = 0xFF000000;
    final img = image(20, 20, (x, y) {
      if (y < 6 || y >= 14) return 0x00000000;
      return y == 6 || y == 13 ? black : white;
    });
    expect(guessBackground(img), isNull);
    final mask = removeSolidBackground(img, fullMask(20, 20), tolerance: 20);
    expect(at(mask, 10, 0), 0);
    expect(at(mask, 10, 10), 255, reason: 'the white body');
    expect(at(mask, 0, 10), 255, reason: 'the body where it meets the edge');
    expect(at(mask, 10, 6), 255, reason: 'the outline');
  });

  test('transparent pixels carry the fill between background areas', () {
    // White border, a transparent ring, white again inside it, the red square in the middle.
    final img = image(20, 20, (x, y) {
      if (x < 2 || y < 2 || x >= 18 || y >= 18) return white;
      if (x < 4 || y < 4 || x >= 16 || y >= 16) return 0x00000000;
      return inSquare(x, y) ? red : white;
    });
    expect(guessBackground(img), white);
    final mask = removeSolidBackground(img, fullMask(20, 20), tolerance: 10);
    expect(at(mask, 0, 0), 0);
    expect(at(mask, 2, 2), 0);
    expect(at(mask, 5, 5), 0);
    expect(at(mask, 10, 10), 255);
  });

  test('the mask passed in is not changed', () {
    final before = fullMask(20, 20);
    removeSolidBackground(redSquare(), before, tolerance: 10);
    expect(before.every((v) => v == 255), isTrue);
  });

  test('the brush erases and restores along a stroke', () {
    // Points are in image coordinates: pixel (x, y) spans [x, x+1) × [y, y+1).
    final erased = brushMask(fullMask(20, 20), 20, 20, [(2.5, 10.5), (17.5, 10.5)], 1, erase: true);
    expect(at(erased, 9, 10), 0);
    expect(at(erased, 17, 11), 0);
    expect(at(erased, 9, 12), 255);
    final restored = brushMask(erased, 20, 20, [(9.5, 10.5)], 1, erase: false);
    expect(at(restored, 9, 10), 255);
    expect(at(restored, 12, 10), 0);
  });

  test('a single brush point clears a disc', () {
    final mask = brushMask(fullMask(20, 20), 20, 20, [(10.5, 10.5)], 3, erase: true);
    expect(at(mask, 10, 10), 0);
    expect(at(mask, 10, 13), 0);
    expect(at(mask, 10, 14), 255);
    expect(at(mask, 13, 13), 255);
  });

  test('resizeMask is bilinear', () {
    expect(resizeMask(Uint8List.fromList([0, 255]), 2, 1, 4, 1), [0, 64, 191, 255]);
    expect(resizeMask(Uint8List.fromList([7]), 1, 1, 3, 2), List.filled(6, 7));
  });

  test('keptFraction counts kept pixels', () {
    expect(keptFraction(Uint8List.fromList([0, 127, 128, 255])), 0.5);
    expect(keptFraction(fullMask(3, 3)), 1);
  });
}
