import 'dart:typed_data';

/// Row-major RGBA8888 image.
class RgbaImage {
  final int width;
  final int height;
  final Uint8List pixels;

  RgbaImage(this.width, this.height, this.pixels) {
    if (width < 0 || height < 0 || pixels.length != width * height * 4) {
      throw ArgumentError(
          'pixels.length ${pixels.length} != $width*$height*4');
    }
  }

  RgbaImage.blank(int width, int height)
      : this(width, height, Uint8List(width * height * 4));
}

/// Multiplies each pixel's alpha by `mask / 255` (one mask byte per pixel).
RgbaImage applyAlphaMask(RgbaImage src, Uint8List mask) {
  if (mask.length != src.width * src.height) {
    throw ArgumentError('mask.length ${mask.length} != ${src.width}*${src.height}');
  }
  final out = Uint8List.fromList(src.pixels);
  for (var i = 0; i < mask.length; i++) {
    out[i * 4 + 3] = (out[i * 4 + 3] * mask[i] / 255).round();
  }
  return RgbaImage(src.width, src.height, out);
}
