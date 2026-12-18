import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/export/export_sink.dart';

/// Save dialogs that answer at once: [saveTo] for a file, [folder] for a folder (null = cancelled).
class _FakeDialogs extends FileSelectorPlatform {
  String? saveTo;
  String? folder;
  String? suggested;

  @override
  Future<FileSaveLocation?> getSaveLocation({
    List<XTypeGroup>? acceptedTypeGroups,
    SaveDialogOptions options = const SaveDialogOptions(),
  }) async {
    suggested = options.suggestedName;
    return saveTo == null ? null : FileSaveLocation(saveTo!);
  }

  @override
  Future<String?> getDirectoryPath({String? initialDirectory, String? confirmButtonText}) async => folder;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const share = MethodChannel('dev.fluttercommunity.plus/share');
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  late Directory tmp;
  late List<Map<Object?, Object?>> sent;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('pindou_share_');
    sent = [];
    messenger.setMockMethodCallHandler(share, (call) async {
      sent.add(call.arguments as Map<Object?, Object?>);
      return 'done';
    });
    messenger.setMockMethodCallHandler(paths, (call) async => tmp.path);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(share, null);
    messenger.setMockMethodCallHandler(paths, null);
    tmp.deleteSync(recursive: true);
  });

  test('the share sheet is anchored where the user tapped (iPad needs it)', () async {
    const at = Rect.fromLTWH(10, 20, 300, 56);
    await SystemExportSink().share([ExportFile('a.png', 'image/png', Uint8List.fromList([1, 2]))], origin: at);
    await SystemExportSink().shareText('A1 ×2', origin: at);
    expect(sent, hasLength(2));
    for (final args in sent) {
      expect([args['originX'], args['originY'], args['originWidth'], args['originHeight']], [10, 20, 300, 56]);
    }
  });

  test('saving to the photo library sends each file over pindou/gallery', () async {
    const gallery = MethodChannel('pindou/gallery');
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(gallery, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(gallery, null));
    await SystemExportSink().saveToGallery([
      ExportFile('a-全图.png', 'image/png', Uint8List.fromList([1, 2])),
      ExportFile('a-A1.jpg', 'image/jpeg', Uint8List.fromList([3])),
    ]);
    expect([for (final c in calls) c.method], ['save', 'save']);
    final first = calls.first.arguments as Map<Object?, Object?>;
    expect(first['name'], 'a-全图.png');
    expect(first['mimeType'], 'image/png');
    expect(first['bytes'], [1, 2]);
    expect((calls.last.arguments as Map<Object?, Object?>)['mimeType'], 'image/jpeg');
  });

  test('a missing gallery channel is reported, not ignored', () async {
    expect(
      () => SystemExportSink().saveToGallery([ExportFile('a.png', 'image/png', Uint8List.fromList([1]))]),
      throwsA(isA<MissingPluginException>()),
    );
  });

  group('saving to files', () {
    late _FakeDialogs dialogs;
    final png = ExportFile('图-全图.png', 'image/png', Uint8List.fromList([1, 2, 3]));

    setUp(() => FileSelectorPlatform.instance = dialogs = _FakeDialogs());

    test('one file goes where the save dialog says, named as suggested', () async {
      dialogs.saveTo = '${tmp.path}/picked.png';
      expect(await SystemExportSink().saveToFiles([png]), '${tmp.path}/picked.png');
      expect(dialogs.suggested, '图-全图.png');
      expect(File('${tmp.path}/picked.png').readAsBytesSync(), [1, 2, 3]);
    });

    test('several files go into the picked folder under their own names', () async {
      dialogs.folder = tmp.path;
      final a1 = ExportFile('图-A1.png', 'image/png', Uint8List.fromList([7]));
      expect(await SystemExportSink().saveToFiles([png, a1]), tmp.path);
      expect(File('${tmp.path}/图-全图.png').readAsBytesSync(), [1, 2, 3]);
      expect(File('${tmp.path}/图-A1.png').readAsBytesSync(), [7]);
    });

    test('cancelling either dialog writes nothing', () async {
      expect(await SystemExportSink().saveToFiles([png]), isNull);
      expect(await SystemExportSink().saveToFiles([png, png]), isNull);
      expect(tmp.listSync(), isEmpty);
    });
  });
}
