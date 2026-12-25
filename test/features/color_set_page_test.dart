import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/color_set.dart';
import 'package:pin_dou/data/color_set_repository.dart';
import 'package:pin_dou/features/common/candy/candy_button.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/features/inventory/color_set_page.dart';

import '../helpers/app_harness.dart';

void main() {
  late TestEnv env;
  late ColorSetRepository repo;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
    repo = ColorSetRepository(env.db);
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    Debouncer.instance.resetForTest();
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await settle(t);
  }

  Future<void> openInventory(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(500, 1200));
    await t.pumpWidget(env.app());
    await settle(t);
    await tap(t, find.text('库存'));
  }

  Future<List<ColorSet>> sets(WidgetTester t) async => (await t.runAsync(repo.all))!;

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  testWidgets('my beads lists the color sets and offers a new one', (t) async {
    final id = (await t.runAsync(() => repo.create(name: '小盒', paletteId: 'mard-221', codes: ['A1', 'H7'])))!;
    await openInventory(t);
    expect(find.text('我的色库'), findsOneWidget);
    expect(find.descendant(of: find.byKey(Key('color-set-$id')), matching: find.text('小盒')), findsOneWidget);
    expect(find.descendant(of: find.byKey(Key('color-set-$id')), matching: find.text('2 色')), findsOneWidget);
    expect(find.byKey(const Key('new-color-set')), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('a new color set: name it, tap beads, save', (t) async {
    await openInventory(t);
    await tap(t, find.byKey(const Key('new-color-set')));
    expect(find.byType(ColorSetPage), findsOneWidget);
    await t.enterText(find.byKey(const Key('color-set-name')), '小盒');
    await tap(t, find.byKey(const Key('pick-A3')));
    await tap(t, find.byKey(const Key('pick-A1')));
    expect(find.text('已选 2 色'), findsOneWidget);
    expect(find.byKey(const Key('picked-A1')), findsOneWidget);
    await tap(t, find.text('保存'));
    expect(find.byType(ColorSetPage), findsNothing);
    final saved = (await sets(t)).single;
    expect((saved.name, saved.paletteId), ('小盒', 'mard-221'));
    expect(saved.codes, ['A3', 'A1']);
    await tearDownApp(t);
  });

  testWidgets('codes can be pasted in a batch; unknown ones are named', (t) async {
    await openInventory(t);
    await tap(t, find.byKey(const Key('new-color-set')));
    await tap(t, find.text('批量添加色号'));
    final box = find.descendant(of: find.byType(CandyDialog), matching: find.byType(TextField));
    await t.enterText(box, 'b5, c2\nzz9 B5');
    await tap(t, find.text('添加'));
    expect(find.text('已选 2 色'), findsOneWidget);
    expect(find.text('加了 2 种；不认识：ZZ9'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('a set can be renamed, trimmed and deleted', (t) async {
    final id = (await t.runAsync(() => repo.create(name: '小盒', paletteId: 'mard-221', codes: ['A1', 'A2'])))!;
    await openInventory(t);
    await tap(t, find.byKey(Key('color-set-$id')));
    expect(find.text('已选 2 色'), findsOneWidget);
    await t.enterText(find.byKey(const Key('color-set-name')), '大盒');
    await tap(t, find.byKey(const Key('pick-A1')));
    await tap(t, find.text('保存'));
    expect((await sets(t)).single.name, '大盒');
    expect((await sets(t)).single.codes, ['A2']);

    await tap(t, find.byKey(Key('color-set-$id')));
    await tap(t, find.byKey(const Key('delete-color-set')));
    await tap(t, find.widgetWithText(CandyButton, '删除'));
    expect(find.byType(ColorSetPage), findsNothing);
    expect(await sets(t), isEmpty);
    await tearDownApp(t);
  });

  testWidgets('an empty name is refused', (t) async {
    await openInventory(t);
    await tap(t, find.byKey(const Key('new-color-set')));
    await t.enterText(find.byKey(const Key('color-set-name')), '  ');
    await tap(t, find.text('保存'));
    expect(find.text('请给色库起个名字（不超过 20 个字）'), findsOneWidget);
    expect(await sets(t), isEmpty);
    await tearDownApp(t);
  });

  testWidgets('leaving with unsaved changes asks first', (t) async {
    await openInventory(t);
    await tap(t, find.byKey(const Key('new-color-set')));
    await tap(t, find.byKey(const Key('pick-A1')));
    await t.tapBack();
    await settle(t);
    expect(find.text('放弃这次修改？'), findsOneWidget);
    await tap(t, find.text('放弃'));
    expect(find.byType(ColorSetPage), findsNothing);
    expect(await sets(t), isEmpty);
    await tearDownApp(t);
  });
}
