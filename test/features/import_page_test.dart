import 'dart:collection';
import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/features/common/image_codec.dart';
import 'package:pin_dou/features/create/draft.dart';
import 'package:pin_dou/features/import/image_importer.dart';
import 'package:pin_dou/platform/platform_caps.dart';

import 'package:pin_dou/features/common/candy/candy_card.dart';
import '../helpers/app_harness.dart';
import '../helpers/images.dart';

class _FakeImporter implements ImageImporter {
  /// Image bytes, null (cancelled) or an [Exception] to throw.
  final results = Queue<Object?>();
  final sources = <ImportSource>[];

  @override
  Future<Uint8List?> pickAndCrop(ImportSource source) async {
    sources.add(source);
    final r = results.removeFirst();
    if (r is Exception) throw r;
    return r as Uint8List?;
  }
}

void main() {
  late _FakeImporter importer;
  late TestEnv env;

  setUp(() {
    Debouncer.instance.resetForTest();
    importer = _FakeImporter();
    env = TestEnv(importer: importer);
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await t.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    Debouncer.instance.resetForTest();
    await t.tap(f);
    await settle(t);
  }

  Future<void> openImport(WidgetTester t) async {
    await t.pumpWidget(env.app());
    await settle(t);
    await tap(t, find.byKey(const Key('new-project')));
  }

  ProviderContainer container(WidgetTester t) =>
      ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
  }

  testWidgets('new project button opens import page', (t) async {
    await openImport(t);
    expect(find.text('从相册选择'), findsOneWidget);
    expect(find.text('拍照'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('the sources are candy cards', (t) async {
    await openImport(t);
    expect(find.ancestor(of: find.text('从相册选择'), matching: find.byType(CandyCard)), findsOneWidget);
    expect(find.ancestor(of: find.text('拍照'), matching: find.byType(CandyCard)), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('desktop picks from files and offers no camera', (t) async {
    env = TestEnv(importer: importer, caps: PlatformCaps.of(TargetPlatform.windows));
    await openImport(t);
    expect(find.text('从文件选择'), findsOneWidget);
    expect(find.text('拍照'), findsNothing);
    expect(find.text('选好图片后，在下一步调整构图'), findsOneWidget);
    expect(find.text('也可以把图片直接拖进窗口'), findsOneWidget);
    await tearDownApp(t);
  });

  /// A real PNG file of [w]×[h] in a temp folder.
  Future<String> pngFile(WidgetTester t, String name, int w, int h) async => (await t.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('pindou_drop_');
        addTearDown(() => dir.delete(recursive: true));
        final f = File('${dir.path}/$name');
        await f.writeAsBytes(await encodePng(solidImage(w, h, 0xFF3366CC)));
        return f.path;
      }))!;

  DropTarget target(WidgetTester t) => t.widget<DropTarget>(find.byType(DropTarget).last);

  Future<void> drop(WidgetTester t, List<String> paths) async {
    target(t).onDragDone!(DropDoneDetails(
        files: [for (final p in paths) DropItemFile(p)], localPosition: Offset.zero, globalPosition: Offset.zero));
    // Reading a real file takes real time, on top of decoding.
    for (var i = 0; i < 50; i++) {
      await settle(t);
      if (find.text('正在读取图片…').evaluate().isEmpty) break;
    }
  }

  testWidgets('desktop: dropping an image on the import page starts like picking it', (t) async {
    env = TestEnv(importer: importer, caps: PlatformCaps.of(TargetPlatform.macOS));
    final path = await pngFile(t, 'cat.PNG', 400, 300);
    await openImport(t);
    await drop(t, ['/somewhere/readme.txt', path]);
    expect(importer.sources, isEmpty, reason: 'no file dialog');
    expect(find.byKey(const Key('page-background')), findsOneWidget);
    final draft = container(t).read(draftProvider)!;
    expect((draft.source.width, draft.source.height), (400, 300));
    await tearDownApp(t);
  });

  testWidgets('desktop: dropping no image says only images can be dropped', (t) async {
    env = TestEnv(importer: importer, caps: PlatformCaps.of(TargetPlatform.windows));
    await openImport(t);
    await drop(t, ['/somewhere/readme.txt']);
    expect(find.text('只能拖入图片（PNG、JPG 等）'), findsOneWidget);
    expect(find.text('从文件选择'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('desktop: a dragged file shows where to let go', (t) async {
    env = TestEnv(importer: importer, caps: PlatformCaps.of(TargetPlatform.linux));
    await openImport(t);
    final at = DropEventDetails(localPosition: Offset.zero, globalPosition: Offset.zero);
    target(t).onDragEntered!(at);
    await t.pump();
    expect(find.text('松开图片，马上开始'), findsOneWidget);
    target(t).onDragExited!(at);
    await t.pump();
    expect(find.text('松开图片，马上开始'), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('phones take no drops', (t) async {
    await openImport(t);
    expect(find.byType(DropTarget), findsNothing);
    expect(find.text('也可以把图片直接拖进窗口'), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('desktop: dropping an image on the works tab starts a new work', (t) async {
    env = TestEnv(importer: importer, caps: PlatformCaps.of(TargetPlatform.macOS));
    final path = await pngFile(t, 'dog.jpg', 200, 100);
    // A real PNG behind a .jpg name decodes all the same.
    await t.pumpWidget(env.app());
    await settle(t);
    expect(target(t).enable, isTrue);
    await drop(t, [path]);
    expect(find.byKey(const Key('page-background')), findsOneWidget);
    final draft = container(t).read(draftProvider)!;
    expect((draft.source.width, draft.source.height), (200, 100));
    await tearDownApp(t);
  });

  testWidgets('desktop: the works tab takes no drops while another page is on top', (t) async {
    env = TestEnv(importer: importer, caps: PlatformCaps.of(TargetPlatform.macOS));
    await openImport(t);
    final targets = t.widgetList<DropTarget>(find.byType(DropTarget, skipOffstage: false)).toList();
    expect(targets.length, 2);
    expect(targets.where((d) => d.enable).length, 1, reason: 'one drop must not start two works');
    await tearDownApp(t);
  });

  testWidgets('empty list offers to start from an image', (t) async {
    await t.pumpWidget(env.app());
    await settle(t);
    await tap(t, find.text('✦ 从一张图片开始 ＋'));
    expect(find.text('从相册选择'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('import goes to background removal', (t) async {
    final png = (await t.runAsync(() => encodePng(solidImage(400, 300, 0xFF3366CC))))!;
    importer.results.add(png);
    await openImport(t);
    await tap(t, find.text('从相册选择'));
    expect(importer.sources, [ImportSource.gallery]);
    expect(find.byKey(const Key('page-background')), findsOneWidget);
    final draft = container(t).read(draftProvider)!;
    expect((draft.source.width, draft.source.height), (400, 300));
    await tearDownApp(t);
  });

  testWidgets('cancel stays on import page silently', (t) async {
    importer.results.add(null);
    await openImport(t);
    await tap(t, find.text('拍照'));
    expect(importer.sources, [ImportSource.camera]);
    expect(find.text('从相册选择'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(CandyDialog), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('undecodable image shows a message', (t) async {
    importer.results.add(Uint8List.fromList([1, 2, 3]));
    await openImport(t);
    await tap(t, find.text('从相册选择'));
    expect(find.text('这张图片打不开，换一张试试'), findsOneWidget);
    expect(find.text('从相册选择'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('denied camera permission explains how to allow it', (t) async {
    importer.results.add(PlatformException(code: 'camera_access_denied'));
    await openImport(t);
    await tap(t, find.text('拍照'));
    expect(find.text('没有相机权限，请到系统设置里允许「拼豆图纸」使用相机'), findsOneWidget);
    expect(find.text('从相册选择'), findsOneWidget);
    expect(find.text('正在读取图片…'), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('other picker or cropper failures show a message', (t) async {
    importer.results.add(PlatformException(code: 'crop_error'));
    importer.results.add(const FileSystemException('gone'));
    await openImport(t);
    await tap(t, find.text('从相册选择'));
    expect(find.text('这张图片打不开，换一张试试'), findsOneWidget);
    await tap(t, find.text('拍照'));
    expect(find.text('这张图片打不开，换一张试试'), findsOneWidget);
    expect(find.text('正在读取图片…'), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('leaving while the image is read is quiet', (t) async {
    final png = (await t.runAsync(() => encodePng(solidImage(400, 300, 0xFF3366CC))))!;
    importer.results.add(png);
    await openImport(t);
    Debouncer.instance.resetForTest();
    await t.tap(find.text('从相册选择'));
    await t.pump(); // decoding needs real time: still reading
    expect(find.text('正在读取图片…'), findsOneWidget);
    await t.tapBack();
    await settle(t);
    expect(find.text('从相册选择'), findsNothing);
    expect(find.byKey(const Key('page-background')), findsNothing);
    await tearDownApp(t);
  });
}
