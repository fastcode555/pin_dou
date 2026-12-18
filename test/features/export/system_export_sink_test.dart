import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/export/export_sink.dart';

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
}
