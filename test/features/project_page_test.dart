import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/progress.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/data/project_store.dart';
import 'package:pin_dou/features/bead/bead_mode_page.dart';
import 'package:pin_dou/features/create/draft.dart';
import 'package:pin_dou/features/editor/editor_page.dart';
import 'package:pin_dou/features/export/export_page.dart';
import 'package:pin_dou/features/generate/generate_page.dart';
import 'package:pin_dou/features/generate/size_page.dart';
import 'package:pin_dou/features/project/project_page.dart';
import 'package:pin_dou/features/project/usage_page.dart';

import 'package:pin_dou/features/common/candy/candy_button.dart';
import 'package:pin_dou/features/common/candy/bead_art.dart';
import 'package:pin_dou/features/common/candy/candy_card.dart';
import '../helpers/app_harness.dart';
import '../helpers/projects.dart';

void main() {
  late TestEnv env;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
  });

  /// Lets drift streams, assets and images load (real time), then rebuilds.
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

  bool shown(Finder f) => f.evaluate().isNotEmpty;

  ProviderContainer container(WidgetTester t) => ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

  final pageLoaded = find.byKey(const Key('edit-pattern'));

  Future<void> openProject(WidgetTester t, int id) async {
    await t.binding.setSurfaceSize(const Size(800, 1700));
    await t.pumpWidget(env.app());
    await settle(t);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/projects/$id');
    await settleUntil(t, () => shown(pageLoaded) || shown(find.text('这个作品打不开了')));
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  Finder inBoard(String board, String text) =>
      find.descendant(of: find.byKey(Key('board-$board')), matching: find.text(text));

  Future<void> chooseMenu(WidgetTester t, String item) async {
    await tap(t, find.byKey(const Key('project-menu')));
    await tap(t, find.text(item));
  }

  Future<void> retune(WidgetTester t, {String item = '调整参数'}) async {
    await chooseMenu(t, item);
    await settleUntil(t, () => shown(find.byType(GeneratePage)) || shown(find.byType(CandyDialog)));
  }

  ProjectStore store() => ProjectStore(env.db, env.root);

  BoardProgress marked(BoardLayout layout, String board, int count) {
    final p = BoardProgress(layout);
    for (var i = 0; i < count; i++) {
      p.setPlaced(board, i, true);
    }
    return p;
  }

  final twoBoards = BoardLayout(BoardType.pegs52, cols: 2, rows: 1);
  final oneBoard = BoardLayout(BoardType.pegs52, cols: 1, rows: 1);

  test('regenerateWarning says what will be lost', () {
    expect(regenerateWarning(hasEdits: true, hasProgress: true), '将重新生成，手动修改会丢失，拼豆进度会清空。');
    expect(regenerateWarning(hasEdits: true, hasProgress: false), '将重新生成，手动修改会丢失。');
    expect(regenerateWarning(hasEdits: false, hasProgress: true), '将重新生成，拼豆进度会清空。');
    expect(regenerateWarning(hasEdits: false, hasProgress: false), isNull);
  });

  testWidgets('shows each board with its progress', (t) async {
    final id = (await t.runAsync(
        () => seedProject(env, name: '小猫', cols: 2, progress: marked(twoBoards, 'A2', 1352))))!;
    await openProject(t, id);
    expect(find.text('小猫'), findsOneWidget);
    expect(inBoard('A1', '0%'), findsOneWidget);
    expect(inBoard('A2', '50%'), findsOneWidget);
    expect(find.textContaining('已拼 25%'), findsOneWidget);
    expect(find.textContaining('共 5,408 颗'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('board overview draws each board with BeadArtView on a candy card', (t) async {
    final id = (await t.runAsync(() => seedProject(env, cols: 2)))!;
    await openProject(t, id);
    for (final b in ['A1', 'A2']) {
      expect(find.descendant(of: find.byKey(Key('board-$b')), matching: find.byType(BeadArtView)), findsOneWidget);
      expect(find.ancestor(of: find.byKey(Key('board-$b')), matching: find.byType(CandyCard)), findsOneWidget);
    }
    expect(t.widget(find.byKey(const Key('edit-pattern'))), isA<CandyButton>());
    expect(t.widget(find.byKey(const Key('usage'))), isA<CandyButton>());
    await tearDownApp(t);
  });

  testWidgets('a finished board shows a tick and an empty one says so', (t) async {
    final grid = BeadGrid(104, 52, 'mard-221');
    for (var y = 0; y < 52; y++) {
      for (var x = 52; x < 104; x++) {
        grid.set(x, y, 1);
      }
    }
    final id = (await t.runAsync(
        () => seedProject(env, cols: 2, grid: grid, progress: marked(twoBoards, 'A2', 2704))))!;
    await openProject(t, id);
    expect(inBoard('A1', '空'), findsOneWidget);
    expect(inBoard('A2', '✓'), findsOneWidget);
    expect(find.textContaining('已拼 100%'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('tapping a board opens bead mode for it', (t) async {
    final id = (await t.runAsync(() => seedProject(env, cols: 2)))!;
    await openProject(t, id);
    await tap(t, find.byKey(const Key('board-A2')));
    await settleUntil(t, () => shown(find.byKey(const Key('page-bead'))));
    expect(find.byKey(const Key('page-bead')), findsOneWidget);
    final bead = t.widget<BeadModePage>(find.byType(BeadModePage));
    expect((bead.projectId, bead.board), (id, 'A2'));
    await tearDownApp(t);
  });

  testWidgets('tapping a board twice opens one bead page', (t) async {
    final id = (await t.runAsync(() => seedProject(env, cols: 2)))!;
    await openProject(t, id);
    Debouncer.instance.resetForTest();
    await t.tap(find.byKey(const Key('board-A2')));
    await t.tap(find.byKey(const Key('board-A2')), warnIfMissed: false);
    await settleUntil(t, () => shown(find.byKey(const Key('page-bead'))));
    expect(find.byType(BeadModePage, skipOffstage: false), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('edit and usage open their pages', (t) async {
    final id = (await t.runAsync(() => seedProject(env)))!;
    await openProject(t, id);
    await tap(t, find.byKey(const Key('edit-pattern')));
    await settleUntil(t, () => shown(find.byKey(const Key('page-editor'))));
    expect(t.widget<EditorPage>(find.byType(EditorPage)).projectId, id);
    await t.tapBack();
    await settle(t);
    expect(shown(pageLoaded), isTrue);
    await tap(t, find.byKey(const Key('usage')));
    await settleUntil(t, () => shown(find.byKey(const Key('page-usage'))));
    expect(t.widget<UsagePage>(find.byType(UsagePage)).projectId, id);
    await tearDownApp(t);
  });

  testWidgets('export opens the export page', (t) async {
    final id = (await t.runAsync(() => seedProject(env)))!;
    await openProject(t, id);
    expect(find.byTooltip('导出'), findsOneWidget);
    await tap(t, find.byKey(const Key('export')));
    await settleUntil(t, () => shown(find.byKey(const Key('page-export'))));
    expect(t.widget<ExportPage>(find.byType(ExportPage)).projectId, id);
    await tearDownApp(t);
  });

  testWidgets('a missing project shows the error', (t) async {
    await openProject(t, 999);
    expect(find.text('这个作品打不开了'), findsOneWidget);
    await tap(t, find.text('返回'));
    expect(find.text('这个作品打不开了'), findsNothing);
    expect(find.byKey(const Key('page-projects')), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('a project whose pattern file is gone shows the error', (t) async {
    final id = (await t.runAsync(() async {
      final id = await seedProject(env);
      for (final f in store().projectDir(id).listSync()) {
        if (f.path.endsWith('.bin')) f.deleteSync();
      }
      return id;
    }))!;
    await openProject(t, id);
    expect(find.text('这个作品打不开了'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('re-tune asks first when the project has edits or progress', (t) async {
    final id = (await t.runAsync(() => seedProject(env, progress: marked(oneBoard, 'A1', 1))))!;
    await openProject(t, id);
    await retune(t);
    expect(find.text('将重新生成，拼豆进度会清空。'), findsOneWidget);
    await tap(t, find.text('取消'));
    expect(find.byType(GeneratePage), findsNothing);
    expect(shown(pageLoaded), isTrue);
    expect(container(t).read(draftProvider), isNull);

    await t.runAsync(() async {
      final grid = (await store().loadGrid(id))..set(5, 5, 2);
      await store().saveEdits(id, grid: grid, thumbnailPng: realPng);
    });
    await settle(t);
    await retune(t);
    expect(find.text('将重新生成，手动修改会丢失，拼豆进度会清空。'), findsOneWidget);
    await tap(t, find.text('继续'));
    await settleUntil(t, () => shown(find.byType(GeneratePage)));
    expect(find.byType(GeneratePage), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('re-tune opens the generate page with the saved parameters', (t) async {
    final id = (await t.runAsync(() => seedProject(env,
        name: '小狗', board: BoardType.pegs104, params: ProcessParams.forPreset(Preset.pet))))!;
    await openProject(t, id);
    await retune(t);
    expect(find.byType(CandyDialog), findsNothing);
    expect(find.byType(GeneratePage), findsOneWidget);
    expect(find.text('小狗'), findsOneWidget);
    final d = container(t).read(draftProvider)!;
    expect(d.projectId, id);
    expect(d.params.preset, Preset.pet);
    expect((d.board, d.cols, d.rows), (BoardType.pegs104, 1, 1));
    expect(d.dirty, isFalse);
    await tearDownApp(t);
  });

  testWidgets('save stays disabled until the re-tuned project changes', (t) async {
    final id = (await t.runAsync(() => seedProject(env, params: ProcessParams.forPreset(Preset.pet))))!;
    await openProject(t, id);
    await retune(t);
    CandyButton save() => t.widget<CandyButton>(find.widgetWithText(CandyButton, '保存'));
    expect(find.textContaining('种颜色'), findsOneWidget);
    expect(save().onPressed, isNull);
    await tap(t, find.text('风景'));
    expect(save().onPressed, isNotNull);
    await tearDownApp(t);
  });

  testWidgets('saving a re-tuned project returns to its page with progress cleared', (t) async {
    final id = (await t.runAsync(() => seedProject(env,
        name: '小狗', params: ProcessParams.forPreset(Preset.pet), progress: marked(oneBoard, 'A1', 100))))!;
    await openProject(t, id);
    expect(find.textContaining('已拼 3%'), findsOneWidget);
    await retune(t);
    await tap(t, find.text('继续'));
    await settleUntil(t, () => shown(find.byType(GeneratePage)));
    await tap(t, find.text('风景'));
    Debouncer.instance.resetForTest();
    await t.tap(find.text('保存'));
    await settleUntil(t, () => !shown(find.byType(GeneratePage)) && shown(pageLoaded));
    expect(find.text('作品名称'), findsNothing);
    expect(find.byType(GeneratePage), findsNothing);
    expect(find.text('小狗'), findsOneWidget);
    expect(find.textContaining('已拼 0%'), findsOneWidget);
    expect(find.text('已保存'), findsOneWidget);
    expect(container(t).read(draftProvider), isNull);
    final loaded = (await t.runAsync(() => store().loadForEditing(id)))!;
    expect(loaded.setup.params.preset, Preset.scenery);
    await tearDownApp(t);
  });

  testWidgets('back from a re-tuned project asks only after changes', (t) async {
    final id = (await t.runAsync(() => seedProject(env, params: ProcessParams.forPreset(Preset.pet))))!;
    await openProject(t, id);
    await retune(t);
    await tap(t, find.text('风景'));
    await t.tapBack();
    await settle(t);
    expect(find.text('放弃这次修改？'), findsOneWidget);
    await tap(t, find.text('放弃'));
    expect(find.byType(GeneratePage), findsNothing);
    expect(shown(pageLoaded), isTrue);
    expect(container(t).read(draftProvider), isNull);

    await retune(t);
    expect(container(t).read(draftProvider)!.params.preset, Preset.pet); // the change was dropped
    await t.tapBack();
    await settle(t);
    expect(find.text('放弃这次修改？'), findsNothing);
    expect(find.byType(GeneratePage), findsNothing);
    expect(shown(pageLoaded), isTrue);
    expect(container(t).read(draftProvider), isNull);
    await tearDownApp(t);
  });

  testWidgets('resize opens the size step on top of the generate page', (t) async {
    final id = (await t.runAsync(() => seedProject(env)))!;
    await openProject(t, id);
    await retune(t, item: '修改板型/块数');
    await settleUntil(t, () => shown(find.byType(SizePage)));
    expect(find.byType(SizePage), findsOneWidget);
    await t.tapBack();
    await settle(t);
    expect(find.byType(SizePage), findsNothing);
    expect(find.byType(GeneratePage), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('re-tune of a project whose source is gone says it cannot open', (t) async {
    final id = (await t.runAsync(() async {
      final id = await seedProject(env);
      await store().sourceFile(id).delete();
      return id;
    }))!;
    await openProject(t, id);
    await chooseMenu(t, '调整参数');
    await settleUntil(t, () => shown(find.text('这个作品打不开了')));
    expect(find.text('这个作品打不开了'), findsOneWidget);
    expect(find.byType(GeneratePage), findsNothing);
    expect(shown(pageLoaded), isTrue);
    await tearDownApp(t);
  });
}
