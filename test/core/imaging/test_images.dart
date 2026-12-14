import 'dart:math';
import 'dart:typed_data';

import 'package:pin_dou/core/imaging/raster.dart';

/// Builds an image from row-major RGBA tuples.
RgbaImage img(int w, int h, List<List<int>> px) {
  final data = Uint8List(w * h * 4);
  for (var i = 0; i < px.length; i++) {
    data.setRange(i * 4, i * 4 + 4, px[i]);
  }
  return RgbaImage(w, h, data);
}

RgbaImage solid(int w, int h, List<int> rgba) =>
    img(w, h, List.filled(w * h, rgba));

List<int> px(RgbaImage im, int x, int y) {
  final i = (y * im.width + x) * 4;
  return im.pixels.sublist(i, i + 4);
}

/// Gradient + fixed-seed noise, opaque.
RgbaImage synthetic(int w, int h, {int seed = 7}) {
  final rnd = Random(seed);
  final data = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      data[i] = (x * 255 ~/ w + rnd.nextInt(21) - 10).clamp(0, 255);
      data[i + 1] = (y * 255 ~/ h + rnd.nextInt(21) - 10).clamp(0, 255);
      data[i + 2] =
          ((x + y) * 127 ~/ (w + h) + 64 + rnd.nextInt(21) - 10).clamp(0, 255);
      data[i + 3] = 255;
    }
  }
  return RgbaImage(w, h, data);
}

const red = [255, 0, 0, 255];
const green = [0, 255, 0, 255];
const blue = [0, 0, 255, 255];
const white = [255, 255, 255, 255];
