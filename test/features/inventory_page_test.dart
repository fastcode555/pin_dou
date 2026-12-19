import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/data/inventory_repository.dart';

import 'package:pin_dou/features/common/candy/bead_art.dart';
import 'package:pin_dou/res/colours.dart';
import '../helpers/app_harness.dart';

void main() {
  late TestEnv env;
  late InventoryRepository repo;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
    repo = InventoryRepository(env.db);
  });

  /// Lets drift streams and asset loads complete, then rebuilds.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pumpAndSettle();
    }
  }

  Future<void> openInventory(WidgetTester t) async {
    await t.pumpWidget(env.app());
    await settle(t);
    await t.tap(find.text('库存'));
    await settle(t);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    Debouncer.instance.resetForTest();
    await t.tap(f);
    await settle(t);
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
  }

  testWidgets('each color is a bead and the search box is white with round corners', (t) async {
    await openInventory(t);
    expect(find.descendant(of: find.byKey(const Key('swatch-A1')), matching: find.byType(BeadDot)), findsOneWidget);
    final search = t.widget<TextField>(find.byKey(const Key('inventory-search'))).decoration!;
    expect(search.filled, isTrue);
    expect(search.fillColor, Colours.card);
    expect((search.border as OutlineInputBorder).borderRadius, BorderRadius.circular(14));
    await tearDownApp(t);
  });

  testWidgets('tap toggles owned and updates stats', (t) async {
    await openInventory(t);
    expect(find.text('已拥有 0 / 221'), findsOneWidget);

    await tap(t, find.byKey(const Key('swatch-A1')));
    expect(find.byKey(const Key('owned-A1')), findsOneWidget);
    expect(find.text('已拥有 1 / 221'), findsOneWidget);

    await tap(t, find.byKey(const Key('swatch-A1')));
    expect(find.byKey(const Key('owned-A1')), findsNothing);
    expect(find.text('已拥有 0 / 221'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('rapid taps on different swatches are all recorded', (t) async {
    await openInventory(t);
    // No debounce reset between taps: logging inventory means ticking many swatches quickly.
    await t.tap(find.byKey(const Key('swatch-A1')));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.byKey(const Key('swatch-A2')));
    await settle(t);
    expect(find.byKey(const Key('owned-A1')), findsOneWidget);
    expect(find.byKey(const Key('owned-A2')), findsOneWidget);
    expect(find.text('已拥有 2 / 221'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('palettes keep separate inventories', (t) async {
    await openInventory(t);
    await tap(t, find.byKey(const Key('swatch-A1')));
    expect(find.byKey(const Key('owned-A1')), findsOneWidget);

    await tap(t, find.text('MARD 291'));
    expect(find.byKey(const Key('owned-A1')), findsNothing);
    expect(find.text('已拥有 0 / 291'), findsOneWidget);

    await tap(t, find.text('MARD 221'));
    expect(find.byKey(const Key('owned-A1')), findsOneWidget);
    expect(find.text('已拥有 1 / 221'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('search by code prefix and owned filter', (t) async {
    await openInventory(t);
    await t.enterText(find.byKey(const Key('inventory-search')), 'a2');
    await settle(t);
    expect(find.byKey(const Key('swatch-A2')), findsOneWidget);
    expect(find.byKey(const Key('swatch-A20')), findsOneWidget);
    expect(find.byKey(const Key('swatch-A1')), findsNothing);
    expect(find.byKey(const Key('swatch-B1')), findsNothing);

    await t.enterText(find.byKey(const Key('inventory-search')), '');
    await t.runAsync(() => repo.setOwned('mard-221', 'C3', true));
    await settle(t);
    await tap(t, find.widgetWithText(FilterChip, '只看已拥有'));
    expect(find.byKey(const Key('swatch-C3')), findsOneWidget);
    expect(find.byKey(const Key('swatch-A1')), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('long press sets count; invalid input rejected', (t) async {
    await openInventory(t);
    await t.longPress(find.byKey(const Key('swatch-A1')));
    await settle(t);
    expect(find.text('设置数量'), findsOneWidget);

    await t.enterText(find.byType(TextField).last, '-3');
    await tap(t, find.text('确定'));
    expect(find.text('请输入 0 或正整数'), findsOneWidget);
    expect(find.byType(CandyDialog), findsOneWidget);

    await t.enterText(find.byType(TextField).last, 'abc');
    await tap(t, find.text('确定'));
    expect(find.text('请输入 0 或正整数'), findsOneWidget);

    await t.enterText(find.byType(TextField).last, '40');
    await tap(t, find.text('确定'));
    expect(find.byType(CandyDialog), findsNothing);
    final entries = (await t.runAsync(() => repo.watch('mard-221').first))!;
    expect(entries['A1']!.owned, isTrue);
    expect(entries['A1']!.count, 40);
    expect(find.byKey(const Key('owned-A1')), findsOneWidget);
    await tearDownApp(t);
  });
}
