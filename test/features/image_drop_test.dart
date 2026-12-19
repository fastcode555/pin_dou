import 'package:image_picker/image_picker.dart' show XFile;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/import/image_drop.dart';

void main() {
  test('the first dropped image is taken, by extension in any case', () {
    final files = [XFile('/a/notes.txt'), XFile('/a/Cat.JPG'), XFile('/b/dog.png')];
    expect(firstDroppedImage(files)?.path, '/a/Cat.JPG');
  });

  test('png, jpg, jpeg, webp, gif, bmp and heic count as images', () {
    for (final ext in ['png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp', 'heic', 'HEIF']) {
      expect(firstDroppedImage([XFile('/x/a.$ext')]), isNotNull, reason: ext);
    }
  });

  test('no image among the dropped files gives nothing', () {
    expect(firstDroppedImage([XFile('/a/notes.txt'), XFile('/a/folder')]), isNull);
    expect(firstDroppedImage(const []), isNull);
  });
}
