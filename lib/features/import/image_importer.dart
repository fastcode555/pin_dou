import 'dart:io';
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
    final CroppedFile? cropped;
    try {
      cropped = await _cropper.cropImage(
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
          IOSUiSettings(
            title: '裁剪',
            doneButtonTitle: '完成',
            cancelButtonTitle: '取消',
            aspectRatioLockEnabled: false,
          ),
        ],
      );
    } catch (_) {
      _deleteQuietly(picked.path);
      rethrow;
    }
    if (cropped == null) {
      _deleteQuietly(picked.path);
      return null;
    }
    // Both files are temporary copies in the app's cache: once read they are
    // only taking up space.
    try {
      return await cropped.readAsBytes();
    } finally {
      _deleteQuietly(picked.path);
      _deleteQuietly(cropped.path);
    }
  }
}

/// Best-effort delete: a file that is already gone or locked is left alone.
void _deleteQuietly(String path) {
  try {
    File(path).deleteSync();
  } on FileSystemException {
    // Nothing to clean up.
  }
}

final imageImporterProvider = Provider<ImageImporter>((_) => PickerImageImporter());
