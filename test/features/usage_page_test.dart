import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/data/inventory_repository.dart';

import 'package:pin_dou/features/common/candy/bead_art.dart';
import 'package:pin_dou/res/candy_theme.dart';
import 'package:pin_dou/res/colours.dart';
import '../helpers/app_harness.dart';
import '../helpers/projects.dart';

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

  /// Boards A1 and A2: five A1 beads on A1, three H7 beads on A2.
  BeadGrid seeded() {
    final g = BeadGrid(104, 52, 'mard-221');
    for (var x = 0; x < 5; x++) {
      g.set(x, 0, a1);
    }
    for (var x = 0; x < 3; x++) {
      g.set(52 + x, 0, h7);
    }
    return g;
  }

  Future<int> seed(WidgetTester t) async => (await t.runAsync(() => seedProject(env, cols: 2, grid: seeded())))!;

  Future<void> stock(WidgetTester t, Future<void> Function(InventoryRepository r) write) async =>
      t.runAsync(() => write(InventoryRepository(env.db)));

  Future<void> openUsage(WidgetTester t, int id) async {
    await t.binding.setSurfaceSize(const Size(800, 1700));
    await t.pumpWidget(env.app());
    await settle(t);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/projects/$id/usage');
    await settleUntil(t, () => shown(find.byKey(const Key('usage-H7'))));
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  Finder row(String code) => find.byKey(Key('usage-$code'));

  Finder inRow(String code, String text) => find.descendant(of: row(code), matching: find.text(text));

  testWidgets('lists colors by count for the whole pattern', (t) async {
    final id = await seed(t);
    await openUsage(t, id);
    expect(find.text('共 8 颗 · 2 种颜色'), findsOneWidget);
    expect(inRow('A1', '×5'), findsOneWidget);
    expect(inRow('H7', '×3'), findsOneWidget);
    expect(t.getTopLeft(row('A1')).dy, lessThan(t.getTopLeft(row('H7')).dy));
    expect(t.widget<ChoiceChip>(find.byKey(const Key('scope-all'))).selected, isTrue);
    await tearDownApp(t);
  });

  testWidgets('switching to a board shows only its beads', (t) async {
    final id = await seed(t);
    await openUsage(t, id);
    await tap(t, find.byKey(const Key('scope-A2')));
    expect(find.text('共 3 颗 · 1 种颜色'), findsOneWidget);
    expect(inRow('H7', '×3'), findsOneWidget);
    expect(row('A1'), findsNothing);
    await tap(t, find.byKey(const Key('scope-all')));
    expect(find.text('共 8 颗 · 2 种颜色'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('compares with the inventory', (t) async {
    final id = await seed(t);
    await stock(t, (r) => r.setCount('mard-221', 'A1', 3));
    await openUsage(t, id);
    expect(inRow('A1', '缺 2'), findsOneWidget);
    expect(inRow('H7', '没有'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('owned colors show 有 without a count and 够 with enough', (t) async {
    final id = await seed(t);
    await stock(t, (r) async {
      await r.setCount('mard-221', 'A1', 10);
      await r.setOwned('mard-221', 'H7', true);
    });
    await openUsage(t, id);
    expect(inRow('A1', '够'), findsOneWidget);
    expect(inRow('H7', '有'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('enough is a mint badge, short a pink one; each color is a bead, counts in the pixel font', (t) async {
    final id = await seed(t);
    await stock(t, (r) async {
      await r.setCount('mard-221', 'A1', 10);
      await r.setCount('mard-221', 'H7', 1);
    });
    await openUsage(t, id);
    Color? badge(String code, String text) => (t
            .widget<Container>(find.ancestor(of: inRow(code, text), matching: find.byType(Container)).first)
            .decoration as BoxDecoration?)
        ?.color;
    expect(badge('A1', '够'), Colours.candyMint);
    expect(badge('H7', '缺 2'), Colours.brandSoft);
    expect(find.descendant(of: row('A1'), matching: find.byType(BeadDot)), findsOneWidget);
    expect(t.widget<Text>(inRow('A1', '×5')).style?.fontFamily, pixelFont);
    await tearDownApp(t);
  });

  testWidgets('an empty inventory marks every color as missing', (t) async {
    final id = await seed(t);
    await openUsage(t, id);
    expect(inRow('A1', '没有'), findsOneWidget);
    expect(inRow('H7', '没有'), findsOneWidget);
    await tearDownApp(t);
  });
}
