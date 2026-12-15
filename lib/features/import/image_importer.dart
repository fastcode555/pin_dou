import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../common/image_codec.dart';

enum ImportSource { gallery, camera }

/// Lets the user pick (or shoot) a photo and roughly crop / rotate it.
abstract class ImageImporter {
  /// Cropped image bytes, or null when the user cancels at any step.
  Future<Uint8List?> pickAndCrop(ImportSource source);
}

class PickerImageImporter implements ImageImporter {
  final ImagePicker _picker;
  final ImageCropper _cropper;

  PickerImageImporter({ImagePicker? picker, ImageCropper? cropper})
      : _picker = picker ?? ImagePicker(),
        _cropper = cropper ?? ImageCropper();

  @override
  Future<Uint8List?> pickAndCrop(ImportSource source) async {
    final picked = await _picker.pickImage(
      source: source == ImportSource.camera ? ImageSource.camera : ImageSource.gallery,
    );
    if (picked == null) return null;
    final cropped = await _cropper.cropImage(
      sourcePath: picked.path,
      // Processing never uses more, and a full-resolution PNG takes seconds to
      // encode on a phone. Both platforms only ever shrink, keeping the aspect.
      maxWidth: maxProcessingSide,
      maxHeight: maxProcessingSide,
      compressFormat: ImageCompressFormat.png,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: '裁剪',
          lockAspectRatio: false,
          initAspectRatio: CropAspectRatioPreset.original,
        ),
        IOSUiSettings(title: '裁剪', aspectRatioLockEnabled: false),
      ],
    );
    if (cropped == null) return null;
    return cropped.readAsBytes();
  }
}

final imageImporterProvider = Provider<ImageImporter>((_) => PickerImageImporter());
