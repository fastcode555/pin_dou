import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/progress.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/data/project_store.dart';

import 'package:pin_dou/res/candy_theme.dart';
import 'package:pin_dou/res/colours.dart';
import '../helpers/app_harness.dart';
import '../helpers/projects.dart';
import '../helpers/viewport.dart';

/// Cell values in mard-221: palette index + 1.
const a1 = 1, h7 = 190;

void main() {
  late TestEnv env;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await t.pump(const Duration(milliseconds: 200));
      await t.pumpAndSettle();
    }
  }

  bool shown(Finder f) => f.evaluate().isNotEmpty;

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

  ProjectStore store() => ProjectStore(env.db, env.root);

  final layout = BoardLayout(BoardType.pegs52, cols: 2, rows: 1);

  /// Boards A1 and A2: A1 holds four beads along its top row — A1, A1, H7,
  /// H7 — and A2 is empty.
  BeadGrid seeded() {
    final g = BeadGrid(104, 52, 'mard-221');
    g.set(0, 0, a1);
    g.set(1, 0, a1);
    g.set(2, 0, h7);
    g.set(3, 0, h7);
    return g;
  }

  Future<int> seed(WidgetTester t, {BoardProgress? progress}) async =>
      (await t.runAsync(() => seedProject(env, cols: 2, grid: seeded(), progress: progress)))!;

  Future<void> openBoard(WidgetTester t, int id, [String board = 'A1']) async {
    await t.binding.setSurfaceSize(const Size(800, 1700));
    await t.pumpWidget(env.app());
    await settle(t);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/projects/$id/board/$board');
    await settleUntil(t, () => shown(find.byKey(const Key('mirror'))));
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  Future<void> tapCell(WidgetTester t, int x, int y) async {
    await t.tapAt(cellCenter(t, x, y, columns: 52, rows: 52));
    await settle(t);
  }

  Future<BoardProgress> stored(WidgetTester t, int id) async =>
      (await t.runAsync(() => store().watchInfo(id).first))!.progress;

  bool chipSelected(WidgetTester t, String code) => t.widget<ChoiceChip>(find.byKey(Key('chip-$code'))).selected;

  bool enabled(WidgetTester t, String key) => t.widget<IconButton>(find.byKey(Key(key))).onPressed != null;

  Finder onChip(String code, String text) => find.descendant(of: find.byKey(Key('chip-$code')), matching: find.text(text));

  testWidgets('tapping a bead marks it and updates the percentage', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    expect(find.text('A1 · 已拼 0%'), findsOneWidget);
    await tapCell(t, 0, 0);
    expect(find.text('A1 · 已拼 25%'), findsOneWidget);
    expect((await stored(t, id)).isPlaced('A1', 0), isTrue);
    await tapCell(t, 0, 0);
    expect(find.text('A1 · 已拼 0%'), findsOneWidget);
    expect((await stored(t, id)).isPlaced('A1', 0), isFalse);
    await tearDownApp(t);
  });

  testWidgets('the percentage is in the pixel font and the chosen color has a pink edge', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    final title = t.widget<Text>(find.text('A1 · 已拼 0%'));
    final spans = (title.textSpan! as TextSpan).children!;
    expect((spans.last as TextSpan).text, '0%');
    expect(spans.last.style?.fontFamily, pixelFont);
    await tap(t, find.byKey(const Key('chip-A1')));
    final chip = t.widget<ChoiceChip>(find.byKey(const Key('chip-A1')));
    expect(chip.side?.color, Colours.brandSoft);
    await tearDownApp(t);
  });

  testWidgets('tapping an empty cell does nothing', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    await tapCell(t, 10, 10);
    expect(find.text('A1 · 已拼 0%'), findsOneWidget);
    expect((await stored(t, id)).isEmpty, isTrue);
    await tearDownApp(t);
  });

  testWidgets('progress is there after leaving and coming back', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    await tapCell(t, 2, 0);
    await t.tapBack();
    await settle(t);
    expect(find.byKey(const Key('page-project')), findsOneWidget);
    await tap(t, find.byKey(const Key('board-A1')));
    await settleUntil(t, () => shown(find.byKey(const Key('mirror'))));
    expect(find.text('A1 · 已拼 25%'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('tapping a color chip highlights it, tapping again clears', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    expect(onChip('H7', '剩 2'), findsOneWidget);
    expect(chipSelected(t, 'H7'), isFalse);
    await tap(t, find.byKey(const Key('chip-H7')));
    expect(chipSelected(t, 'H7'), isTrue);
    expect(chipSelected(t, 'A1'), isFalse);
    await tap(t, find.byKey(const Key('chip-H7')));
    expect(chipSelected(t, 'H7'), isFalse);
    await tearDownApp(t);
  });

  testWidgets('long-pressing a color marks all of its beads, undo restores', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    await t.longPress(find.byKey(const Key('chip-H7')));
    await settle(t);
    expect(find.text('A1 · 已拼 50%'), findsOneWidget);
    expect(find.text('已把 H7 全部标为已拼'), findsOneWidget);
    expect(onChip('H7', '✓'), findsOneWidget);
    final marked = await stored(t, id);
    expect([marked.isPlaced('A1', 2), marked.isPlaced('A1', 3)], [true, true]);
    await tap(t, find.text('撤销'));
    expect(find.text('A1 · 已拼 0%'), findsOneWidget);
    expect((await stored(t, id)).isEmpty, isTrue);
    await tearDownApp(t);
  });

  testWidgets('long-pressing a finished color clears its marks, undo restores', (t) async {
    final done = BoardProgress(layout)
      ..setPlaced('A1', 2, true)
      ..setPlaced('A1', 3, true);
    final id = await seed(t, progress: done);
    await openBoard(t, id);
    expect(find.text('A1 · 已拼 50%'), findsOneWidget);
    await t.longPress(find.byKey(const Key('chip-H7')));
    await settle(t);
    expect(find.text('A1 · 已拼 0%'), findsOneWidget);
    expect(find.text('已取消 H7 的已拼标记'), findsOneWidget);
    await tap(t, find.text('撤销'));
    expect(find.text('A1 · 已拼 50%'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('next board moves to A2', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    expect(enabled(t, 'prev-board'), isFalse);
    await tap(t, find.byKey(const Key('chip-H7')));
    await tap(t, find.byKey(const Key('next-board')));
    expect(find.text('A2 · 空板'), findsOneWidget);
    expect(enabled(t, 'next-board'), isFalse);
    await tap(t, find.byKey(const Key('prev-board')));
    expect(find.text('A1 · 已拼 0%'), findsOneWidget);
    expect(enabled(t, 'prev-board'), isFalse);
    expect(chipSelected(t, 'H7'), isFalse);
    await tearDownApp(t);
  });

  testWidgets('mirror flips where taps land', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    await tap(t, find.byKey(const Key('mirror')));
    expect(t.widget<IconButton>(find.byKey(const Key('mirror'))).isSelected, isTrue);
    await tapCell(t, 51, 0);
    expect(find.text('A1 · 已拼 25%'), findsOneWidget);
    expect((await stored(t, id)).isPlaced('A1', 0), isTrue);
    await tearDownApp(t);
  });

  testWidgets('keeps the screen awake while open', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    expect(env.screenAwake.awake, isTrue);
    await t.tapBack();
    await settle(t);
    expect(env.screenAwake.awake, isFalse);
    await tearDownApp(t);
  });

  testWidgets('opening a board while the last one is still closing keeps the screen awake', (t) async {
    final id = await seed(t);
    await openBoard(t, id);
    await t.tapBack();
    // The closing page is still mounted while its pop animation runs.
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('page-bead')), findsOneWidget);
    GoRouter.of(t.element(find.byType(Scaffold).first)).push('/projects/$id/board/A2');
    await settleUntil(t, () => shown(find.text('A2 · 空板')));
    expect(find.byKey(const Key('page-bead')), findsOneWidget);
    expect(env.screenAwake.awake, isTrue);
    await tearDownApp(t);
  });

  testWidgets('an unknown board opens the first one', (t) async {
    final id = await seed(t);
    await openBoard(t, id, 'Z9');
    expect(find.text('A1 · 已拼 0%'), findsOneWidget);
    await tearDownApp(t);
  });
}
