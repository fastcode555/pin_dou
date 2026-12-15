import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

enum ImportSource { gallery, camera }

/// Lets the user pick (or shoot) a photo and roughly crop / rotate it.
abstract class ImageImporter {
  /// Cropped image bytes, or null when the user cancels at any step.
  Future<Uint8List?> pickAndCrop(ImportSource source);
}

class PickerImageImporter implements ImageImporter {
  @override
  Future<Uint8List?> pickAndCrop(ImportSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source == ImportSource.camera ? ImageSource.camera : ImageSource.gallery,
    );
    if (picked == null) return null;
    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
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
