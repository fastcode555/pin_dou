import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/common/image_codec.dart';
import 'package:pin_dou/features/create/draft.dart';
import 'package:pin_dou/features/import/image_importer.dart';

import '../helpers/app_harness.dart';
import '../helpers/images.dart';

class _FakeImporter implements ImageImporter {
  final results = Queue<Uint8List?>();
  final sources = <ImportSource>[];

  @override
  Future<Uint8List?> pickAndCrop(ImportSource source) async {
    sources.add(source);
    return results.removeFirst();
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

  testWidgets('empty list offers to start from an image', (t) async {
    await t.pumpWidget(env.app());
    await settle(t);
    await tap(t, find.text('从一张图片开始'));
    expect(find.text('从相册选择'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('picking an image starts a draft and goes to size page', (t) async {
    final png = (await t.runAsync(() => encodePng(solidImage(400, 300, 0xFF3366CC))))!;
    importer.results.add(png);
    await openImport(t);
    await tap(t, find.text('从相册选择'));
    expect(importer.sources, [ImportSource.gallery]);
    expect(find.text('尺寸与构图'), findsOneWidget);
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
    expect(find.byType(AlertDialog), findsNothing);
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
}
