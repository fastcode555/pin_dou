import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/imaging/background.dart';
import '../core/imaging/raster.dart';

/// Finds the main subject of a picture (spec 4, F2): Vision on iOS 17+, the
/// bundled U²-Net-P model on Android.
abstract class SubjectSegmenter {
  /// Whether this device can find subjects at all.
  Future<bool> available();

  /// Subject mask at [img]'s size (0 background … 255 subject); null when no
  /// subject was found. Throws when segmentation fails.
  Future<Uint8List?> foregroundMask(RgbaImage img);
}

/// [SubjectSegmenter] over the `pindou/segmenter` channel:
/// - `available` → bool;
/// - `mask` with {width, height, rgba} → null, or {width, height, mask} with one
///   byte per pixel at any size; it is scaled to the image here.
class ChannelSubjectSegmenter implements SubjectSegmenter {
  static const channel = MethodChannel('pindou/segmenter');

  @override
  Future<bool> available() async {
    try {
      return await channel.invokeMethod<bool>('available') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<Uint8List?> foregroundMask(RgbaImage img) async {
    final r = await channel
        .invokeMapMethod<String, Object?>('mask', {'width': img.width, 'height': img.height, 'rgba': img.pixels});
    if (r == null) return null;
    final w = r['width']! as int, h = r['height']! as int, mask = r['mask']! as Uint8List;
    if (w == img.width && h == img.height) return mask;
    return resizeMask(mask, w, h, img.width, img.height);
  }
}

final subjectSegmenterProvider = Provider<SubjectSegmenter>((_) => ChannelSubjectSegmenter());
