import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/data/project_store.dart';
import 'package:pin_dou/features/common/image_codec.dart';
import 'package:pin_dou/features/create/draft.dart';
import 'package:pin_dou/features/generate/generate_page.dart';
import 'package:pin_dou/features/projects/project_card.dart';

import '../helpers/app_harness.dart';
import '../helpers/images.dart';

void main() {
  late TestEnv env;
  late ProjectStore store;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
    store = ProjectStore(env.db, env.root);
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await t.pump(const Duration(milliseconds: 200));
      await t.pumpAndSettle();
    }
  }

  /// Opening and saving do real file I/O, which advances one step per real-time slice.
  Future<void> settleUntil(WidgetTester t, bool Function() done) async {
    for (var i = 0; i < 80 && !done(); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await settle(t);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    Debouncer.instance.resetForTest();
    await t.tap(f);
    await settle(t);
  }

  bool onGeneratePage() => find.byType(GeneratePage).evaluate().isNotEmpty;

  ProviderContainer container(WidgetTester t) =>
      ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

  Future<int> savePetProject(WidgetTester t, String name) async => (await t.runAsync(() async {
        final png = await encodePng(quadImage(64, 64));
        return store.create(
          name: name,
          setup: ProjectSetup(
            paletteId: 'mard-221',
            board: BoardType.pegs104,
            cols: 1,
            rows: 1,
            params: ProcessParams.forPreset(Preset.pet),
            composition: const Composition(),
          ),
          sourcePng: png,
          grid: BeadGrid(104, 104, 'mard-221')..set(0, 0, 1),
          thumbnailPng: png,
        );
      }))!;

  Future<void> pumpApp(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(800, 1700));
    await t.pumpWidget(env.app());
    await settle(t);
  }

  Future<void> openCard(WidgetTester t, String name) async {
    Debouncer.instance.resetForTest();
    await t.tap(find.text(name));
    await settleUntil(t, () => onGeneratePage() || find.text('这个作品打不开了').evaluate().isNotEmpty);
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  testWidgets('tapping a card opens it with saved params', (t) async {
    final id = await savePetProject(t, '小狗');
    await pumpApp(t);
    await openCard(t, '小狗');
    expect(find.byType(GeneratePage), findsOneWidget);
    expect(find.text('小狗'), findsOneWidget); // title
    expect(find.textContaining('种颜色'), findsOneWidget);
    final d = container(t).read(draftProvider)!;
    expect(d.projectId, id);
    expect(d.params.preset, Preset.pet);
    expect((d.board, d.cols, d.rows), (BoardType.pegs104, 1, 1));
    expect(d.dirty, isFalse);
    await tearDownApp(t);
  });

  testWidgets('re-save overwrites the same project', (t) async {
    final id = await savePetProject(t, '小狗');
    await pumpApp(t);
    await openCard(t, '小狗');
    await tap(t, find.text('风景'));
    Debouncer.instance.resetForTest();
    await t.tap(find.text('保存'));
    await settleUntil(t, () => !onGeneratePage());
    expect(find.byType(GeneratePage), findsNothing);
    expect(find.byType(ProjectCard), findsOneWidget);
    expect(find.text('已保存'), findsOneWidget);
    final loaded = (await t.runAsync(() => store.loadForEditing(id)))!;
    expect(loaded.name, '小狗');
    expect(loaded.setup.params.preset, Preset.scenery);
    expect(container(t).read(draftProvider), isNull);
    await tearDownApp(t);
  });

  testWidgets('back asks only after changes', (t) async {
    await savePetProject(t, '小狗');
    await pumpApp(t);
    await openCard(t, '小狗');
    await tap(t, find.text('风景'));
    await t.pageBack();
    await settle(t);
    expect(find.text('放弃这次修改？'), findsOneWidget);
    await tap(t, find.text('放弃'));
    expect(find.byType(GeneratePage), findsNothing);
    expect(find.byType(ProjectCard), findsOneWidget);
    expect(container(t).read(draftProvider), isNull);

    await openCard(t, '小狗');
    expect(container(t).read(draftProvider)!.params.preset, Preset.pet); // the change was dropped
    await t.pageBack();
    await settle(t);
    expect(find.text('放弃这次修改？'), findsNothing);
    expect(find.byType(GeneratePage), findsNothing);
    expect(container(t).read(draftProvider), isNull);
    await tearDownApp(t);
  });

  testWidgets('missing source shows an error page', (t) async {
    final id = await savePetProject(t, '小狗');
    await t.runAsync(() => store.sourceFile(id).delete());
    await pumpApp(t);
    await openCard(t, '小狗');
    expect(find.text('这个作品打不开了'), findsOneWidget);
    await tap(t, find.text('返回'));
    expect(find.text('这个作品打不开了'), findsNothing);
    expect(find.byType(ProjectCard), findsOneWidget);
    await tearDownApp(t);
  });
}
