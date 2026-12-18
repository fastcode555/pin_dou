import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pin_dou/features/import/image_importer.dart';

class _FakePicker extends ImagePicker {
  XFile? result;
  ImageSource? source;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.source = source;
    return result;
  }
}

class _FakeCropper extends ImageCropper {
  CroppedFile? result;
  String? sourcePath;
  int? maxWidth;
  int? maxHeight;
  ImageCompressFormat? format;
  List<PlatformUiSettings>? uiSettings;

  @override
  Future<CroppedFile?> cropImage({
    required String sourcePath,
    int? maxWidth,
    int? maxHeight,
    CropAspectRatio? aspectRatio,
    ImageCompressFormat compressFormat = ImageCompressFormat.jpg,
    int compressQuality = 90,
    List<PlatformUiSettings>? uiSettings,
  }) async {
    this.sourcePath = sourcePath;
    this.maxWidth = maxWidth;
    this.maxHeight = maxHeight;
    format = compressFormat;
    this.uiSettings = uiSettings;
    return result;
  }
}

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('pindou_import_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('crops the picked photo as PNG no larger than processing uses', () async {
    final cropped = File('${dir.path}/cropped.png')..writeAsBytesSync([1, 2, 3]);
    final picker = _FakePicker()..result = XFile('${dir.path}/picked.jpg');
    final cropper = _FakeCropper()..result = CroppedFile(cropped.path);
    final bytes = await PickerImageImporter(picker: picker, cropper: cropper).pickAndCrop(ImportSource.camera);
    expect(bytes, [1, 2, 3]);
    expect(picker.source, ImageSource.camera);
    expect(cropper.sourcePath, '${dir.path}/picked.jpg');
    expect(cropper.format, ImageCompressFormat.png);
    // Encoding a full-resolution PNG takes seconds on a phone; processing caps at 1600 anyway.
    expect((cropper.maxWidth, cropper.maxHeight), (1600, 1600));
  });

  test('deletes the picked and cropped files after reading them', () async {
    final picked = File('${dir.path}/picked.jpg')..writeAsBytesSync([9]);
    final cropped = File('${dir.path}/cropped.png')..writeAsBytesSync([1, 2, 3]);
    final picker = _FakePicker()..result = XFile(picked.path);
    final cropper = _FakeCropper()..result = CroppedFile(cropped.path);
    final bytes = await PickerImageImporter(picker: picker, cropper: cropper).pickAndCrop(ImportSource.gallery);
    expect(bytes, [1, 2, 3]);
    expect(picked.existsSync(), isFalse);
    expect(cropped.existsSync(), isFalse);
  });

  test('deletes the picked file when cropping is cancelled', () async {
    final picked = File('${dir.path}/picked.jpg')..writeAsBytesSync([9]);
    final picker = _FakePicker()..result = XFile(picked.path);
    final result = await PickerImageImporter(picker: picker, cropper: _FakeCropper()).pickAndCrop(ImportSource.gallery);
    expect(result, isNull);
    expect(picked.existsSync(), isFalse);
  });

  test('cropper screens are titled in Chinese', () async {
    final cropped = File('${dir.path}/cropped.png')..writeAsBytesSync([1]);
    final picker = _FakePicker()..result = XFile('${dir.path}/picked.jpg');
    final cropper = _FakeCropper()..result = CroppedFile(cropped.path);
    await PickerImageImporter(picker: picker, cropper: cropper).pickAndCrop(ImportSource.gallery);
    final ios = cropper.uiSettings!.whereType<IOSUiSettings>().single;
    expect(ios.title, '裁剪');
    expect(ios.doneButtonTitle, '完成');
    expect(ios.cancelButtonTitle, '取消');
    expect(cropper.uiSettings!.whereType<AndroidUiSettings>().single.toolbarTitle, '裁剪');
  });

  test('cancelling the picker or the cropper gives null', () async {
    final cropper = _FakeCropper();
    expect(await PickerImageImporter(picker: _FakePicker(), cropper: cropper).pickAndCrop(ImportSource.gallery),
        isNull);
    expect(cropper.sourcePath, isNull);
    final picker = _FakePicker()..result = XFile('${dir.path}/picked.jpg');
    expect(await PickerImageImporter(picker: picker, cropper: cropper).pickAndCrop(ImportSource.gallery), isNull);
    expect(picker.source, ImageSource.gallery);
  });

  test('without cropping reads the picked file and leaves it alone', () async {
    // On desktop the picker hands back the user's own file, not a temporary copy.
    final picked = File('${dir.path}/picked.png')..writeAsBytesSync([4, 5, 6]);
    final picker = _FakePicker()..result = XFile(picked.path);
    final cropper = _FakeCropper();
    final bytes =
        await PickerImageImporter(picker: picker, cropper: cropper, crop: false).pickAndCrop(ImportSource.gallery);
    expect(bytes, [4, 5, 6]);
    expect(cropper.sourcePath, isNull);
    expect(picked.existsSync(), isTrue);
  });
}
