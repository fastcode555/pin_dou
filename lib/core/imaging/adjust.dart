import 'dart:typed_data';

import 'raster.dart';

int _clamp255(double v) => v < 0 ? 0 : (v > 255 ? 255 : v.round());

/// Brightness → contrast → saturation, each −100..100 (clamped). Alpha untouched.
RgbaImage adjustColors(RgbaImage src,
    {int contrast = 0, int saturation = 0, int brightness = 0}) {
  final ct = contrast.clamp(-100, 100);
  final sat = saturation.clamp(-100, 100);
  final br = brightness.clamp(-100, 100);
  if (ct == 0 && sat == 0 && br == 0) {
    return RgbaImage(src.width, src.height, Uint8List.fromList(src.pixels));
  }
  final c = ct * 1.28;
  final f = 259 * (c + 255) / (255 * (259 - c));
  final satFactor = 1 + sat / 100;
  final p = src.pixels;
  final out = Uint8List(p.length);
  for (var i = 0; i < p.length; i += 4) {
    final rgb = <double>[0, 0, 0];
    for (var k = 0; k < 3; k++) {
      var v = _clamp255(p[i + k] + br * 1.28).toDouble();
      v = _clamp255(f * (v - 128) + 128).toDouble();
      rgb[k] = v;
    }
    final gray = 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2];
    for (var k = 0; k < 3; k++) {
      out[i + k] = _clamp255(gray + (rgb[k] - gray) * satFactor);
    }
    out[i + 3] = p[i + 3];
  }
  return RgbaImage(src.width, src.height, out);
}
