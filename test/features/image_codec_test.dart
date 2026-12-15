import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/raster.dart';
import 'package:pin_dou/features/common/image_codec.dart';

import '../helpers/images.dart';

void main() {
  testWidgets('png round trip keeps pixels and alpha', (t) async {
    final src = quadImage(4, 4)..pixels[3] = 128; // top-left pixel half transparent
    final out = (await t.runAsync(() async => decodeForProcessing(await encodePng(src))))!;
    expect(out.width, 4);
    expect(out.height, 4);
    expect(out.pixels, src.pixels); // straight alpha: RGB of the translucent pixel unchanged
  });

  testWidgets('png round trip keeps translucent colors', (t) async {
    // Soft edges of transparent stickers: RgbaImage is straight alpha, not premultiplied.
    final src = RgbaImage(3, 1, Uint8List.fromList([100, 50, 20, 128, 128, 128, 128, 128, 10, 200, 30, 200]));
    final out = (await t.runAsync(() async => decodeForProcessing(await encodePng(src))))!;
    for (var i = 0; i < src.pixels.length; i++) {
      expect((out.pixels[i] - src.pixels[i]).abs(), lessThanOrEqualTo(2), reason: 'byte $i: ${out.pixels}');
    }
  });

  testWidgets('downscales long side to 1600, keeps aspect, never upscales', (t) async {
    final big = (await t.runAsync(
        () async => decodeForProcessing(await encodePng(solidImage(3200, 2400, 0xFF336699)))))!;
    expect((big.width, big.height), (1600, 1200));
    final small = (await t.runAsync(
        () async => decodeForProcessing(await encodePng(solidImage(300, 500, 0xFF336699)))))!;
    expect((small.width, small.height), (300, 500));
  });

  testWidgets('undecodable bytes throw FormatException', (t) async {
    await t.runAsync(() async {
      await expectLater(decodeForProcessing(Uint8List.fromList([1, 2, 3])), throwsFormatException);
    });
  });
}
