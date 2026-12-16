import 'dart:typed_data';

import 'package:pin_dou/core/imaging/raster.dart';

/// Opaque [w]×[h] image filled with [argb].
RgbaImage solidImage(int w, int h, int argb) {
  final px = Uint8List(w * h * 4);
  for (var i = 0; i < px.length; i += 4) {
    px[i] = (argb >> 16) & 0xFF;
    px[i + 1] = (argb >> 8) & 0xFF;
    px[i + 2] = argb & 0xFF;
    px[i + 3] = (argb >> 24) & 0xFF;
  }
  return RgbaImage(w, h, px);
}

/// [w]×[h] image whose left half is transparent and right half is [argb], as after background removal.
RgbaImage leftClearImage(int w, int h, int argb) {
  final img = solidImage(w, h, argb);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w ~/ 2; x++) {
      img.pixels[(y * w + x) * 4 + 3] = 0;
    }
  }
  return img;
}

/// Quadrants: top-left red, top-right green, bottom-left blue, bottom-right white.
RgbaImage quadImage(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final left = x < w / 2, top = y < h / 2;
      final c = top ? (left ? 0xFF0000 : 0x00FF00) : (left ? 0x0000FF : 0xFFFFFF);
      final i = (y * w + x) * 4;
      px[i] = (c >> 16) & 0xFF;
      px[i + 1] = (c >> 8) & 0xFF;
      px[i + 2] = c & 0xFF;
      px[i + 3] = 255;
    }
  }
  return RgbaImage(w, h, px);
}
