import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/progress.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/features/bead/board_celebration.dart';

import '../helpers/app_harness.dart';
import '../helpers/projects.dart';
import '../helpers/viewport.dart';

/// Cell values in mard-221: palette index + 1.
const a1 = 1;

void main() {
  group('BoardCelebration', () {
    Widget host({bool reduce = false, bool hasNext = true, VoidCallback? onNext}) => MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
              child: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => BoardCelebration.show(context,
                        title: 'A1 拼完啦！', beads: 40, hasNext: hasNext, onNext: onNext ?? () {}),
                    child: const Text('go'),
                  ),
                ),
              ),
            ),
          ),
        );

    testWidgets('beads fall for 1.5 s around the card, then only the card stays', (t) async {
      await t.pumpWidget(host());
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('A1 拼完啦！'), findsOneWidget);
      expect(find.byKey(const Key('falling-beads')), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1400));
      await t.pump();
      expect(find.byKey(const Key('falling-beads')), findsNothing);
      expect(find.text('A1 拼完啦！'), findsOneWidget);
      expect(t.binding.transientCallbackCount, 0);
    });

    testWidgets('no falling beads when animations are disabled', (t) async {
      await t.pumpWidget(host(reduce: true));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.text('A1 拼完啦！'), findsOneWidget);
      expect(find.byKey(const Key('falling-beads')), findsNothing);
    });

    testWidgets('「下一块」 closes and calls back; 「留在这里」 only closes', (t) async {
      var next = 0;
      await t.pumpWidget(host(onNext: () => next++));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      Debouncer.instance.resetForTest();
      await t.tap(find.text('留在这里'));
      await t.pumpAndSettle();
      expect(find.text('A1 拼完啦！'), findsNothing);
      expect(next, 0);
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      Debouncer.instance.resetForTest();
      await t.tap(find.text('下一块'));
      await t.pumpAndSettle();
      expect(find.text('A1 拼完啦！'), findsNothing);
      expect(next, 1);
    });

    testWidgets('without a next board there is no 「下一块」', (t) async {
      await t.pumpWidget(host(hasNext: false));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.text('下一块'), findsNothing);
      expect(find.text('留在这里'), findsOneWidget);
    });
  });

  group('bead mode', () {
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

    /// Boards A1 (two beads on its top row) and A2 (one bead, or none when [emptyA2]).
    BeadGrid grid({bool emptyA2 = false}) {
      final g = BeadGrid(104, 52, 'mard-221');
      g.set(0, 0, a1);
      g.set(1, 0, a1);
      if (!emptyA2) g.set(52, 0, a1);
      return g;
    }

    Future<int> seed(WidgetTester t, {BoardProgress? progress, bool emptyA2 = false}) async =>
        (await t.runAsync(() => seedProject(env, cols: 2, grid: grid(emptyA2: emptyA2), progress: progress)))!;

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

    Future<void> tapText(WidgetTester t, String text) async {
      Debouncer.instance.resetForTest();
      await t.tap(find.text(text));
      await settle(t);
    }

    testWidgets('finishing a board celebrates once', (t) async {
      final id = await seed(t);
      await openBoard(t, id);
      await tapCell(t, 0, 0);
      expect(find.text('A1 拼完啦！'), findsNothing);
      await tapCell(t, 1, 0);
      expect(find.text('A1 拼完啦！'), findsOneWidget);
      await tapText(t, '留在这里');
      expect(find.text('A1 拼完啦！'), findsNothing);
      await tapCell(t, 1, 0);
      await tapCell(t, 1, 0);
      expect(find.text('A1 · 已拼 100%'), findsOneWidget);
      expect(find.text('A1 拼完啦！'), findsNothing, reason: 'once per board while the page is open');
      await tearDownApp(t);
    });

    testWidgets('finishing the last board says the whole work is done', (t) async {
      final progress = BoardProgress(BoardLayout(BoardType.pegs52, cols: 2, rows: 1))..setPlaced('A2', 0, true);
      final id = await seed(t, progress: progress);
      await openBoard(t, id);
      await tapCell(t, 0, 0);
      await tapCell(t, 1, 0);
      expect(find.text('整幅作品完成！'), findsOneWidget);
      expect(find.text('A1 拼完啦！'), findsNothing);
      expect(find.text('下一块'), findsNothing);
      await tearDownApp(t);
    });

    testWidgets('an empty board never celebrates', (t) async {
      final id = await seed(t, emptyA2: true);
      await openBoard(t, id, 'A2');
      expect(find.text('A2 · 空板'), findsOneWidget);
      await tapCell(t, 0, 0);
      expect(find.text('A2 拼完啦！'), findsNothing);
      expect(find.text('整幅作品完成！'), findsNothing);
      await tearDownApp(t);
    });

    testWidgets('「下一块」 moves to the next board', (t) async {
      final id = await seed(t);
      await openBoard(t, id);
      await tapCell(t, 0, 0);
      await tapCell(t, 1, 0);
      await tapText(t, '下一块');
      expect(find.text('A2 · 已拼 0%'), findsOneWidget);
      await tearDownApp(t);
    });
  });
}
