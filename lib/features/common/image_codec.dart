import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../core/imaging/raster.dart';

const _undecodable = '这张图片打不开，换一张试试';

/// Longest side, in pixels, an imported image is processed at.
const maxProcessingSide = 1600;

/// Decodes [bytes] with the platform codec, shrinking so the long side is at most
/// [maxSide] (never enlarging). Pixels are straight (non-premultiplied) RGBA.
Future<RgbaImage> decodeForProcessing(Uint8List bytes, {int maxSide = maxProcessingSide}) async {
  final ui.ImmutableBuffer buffer;
  final ui.ImageDescriptor descriptor;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
  } catch (_) {
    throw const FormatException(_undecodable);
  }
  final w = descriptor.width, h = descriptor.height;
  final scale = math.min(1.0, maxSide / math.max(w, h));
  final codec = await descriptor.instantiateCodec(
    targetWidth: math.max(1, (w * scale).round()),
    targetHeight: math.max(1, (h * scale).round()),
  );
  try {
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final out = RgbaImage(image.width, image.height, data!.buffer.asUint8List());
    image.dispose();
    return out;
  } catch (_) {
    throw const FormatException(_undecodable);
  } finally {
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}

/// Uploads [img] (straight RGBA) as a `ui.Image`, e.g. for a CustomPainter.
Future<ui.Image> rgbaToUiImage(RgbaImage img) {
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(
      _premultiplied(img.pixels), img.width, img.height, ui.PixelFormat.rgba8888, c.complete);
  return c.future;
}

/// `decodeImageFromPixels` reads rgba8888 as premultiplied alpha; [RgbaImage]
/// is straight. Fully opaque images are passed through without copying.
Uint8List _premultiplied(Uint8List px) {
  Uint8List? out;
  for (var i = 3; i < px.length; i += 4) {
    final a = px[i];
    if (a == 255) continue;
    out ??= Uint8List.fromList(px);
    out[i - 3] = (px[i - 3] * a + 127) ~/ 255;
    out[i - 2] = (px[i - 2] * a + 127) ~/ 255;
    out[i - 1] = (px[i - 1] * a + 127) ~/ 255;
  }
  return out ?? px;
}

/// PNG bytes of [img].
Future<Uint8List> encodePng(RgbaImage img) async {
  final image = await rgbaToUiImage(img);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
