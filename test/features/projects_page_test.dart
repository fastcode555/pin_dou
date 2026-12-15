import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/data/project_store.dart';
import 'package:pin_dou/features/import/import_page.dart';
import 'package:pin_dou/features/projects/project_card.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../helpers/projects.dart';

void main() {
  late TestEnv env;
  late ProjectStore store;

  setUp(() {
    // Taps are debounced for 500 ms of wall-clock time across the app.
    Debouncer.instance.resetForTest();
    env = TestEnv();
    store = ProjectStore(env.db, env.root);
  });

  Future<int> create(WidgetTester t, String name) async => (await t.runAsync(() => store.create(
        name: name,
        setup: testSetup(),
        sourcePng: tinyPng(),
        grid: BeadGrid(52, 52, 'mard-221'),
        thumbnailPng: tinyPng(),
      )))!;

  Future<void> pumpApp(WidgetTester t) async {
    await t.pumpWidget(env.app());
    await t.pumpAndSettle();
  }

  /// Lets drift streams emit, then rebuilds.
  Future<void> settle(WidgetTester t) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
  }

  testWidgets('empty state', (t) async {
    await pumpApp(t);
    await settle(t);
    expect(find.text('还没有作品'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('tapping 新建 twice opens one import page', (t) async {
    await pumpApp(t);
    await settle(t);
    await t.tap(find.byKey(const Key('new-project')));
    await t.tap(find.byKey(const Key('new-project')), warnIfMissed: false);
    await settle(t);
    expect(find.byType(ImportPage, skipOffstage: false), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('tapping a card opens the project page', (t) async {
    // Real images: the thumbnail decodes while the project page loads.
    await t.runAsync(() => seedProject(env, name: '小猫'));
    await pumpApp(t);
    await settle(t);
    Debouncer.instance.resetForTest();
    // The card's centre: its name sits under the tab bar on this small screen.
    await t.tap(find.byType(ProjectCard));
    for (var i = 0; i < 6 && find.byKey(const Key('edit-pattern')).evaluate().isEmpty; i++) {
      await settle(t);
    }
    expect(find.byKey(const Key('page-project')), findsOneWidget);
    expect(find.byKey(const Key('edit-pattern')), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('lists projects newest first with summary', (t) async {
    await create(t, '旧');
    await create(t, '新');
    await pumpApp(t);
    await settle(t);
    // Two-column grid: the first (newest) card is on the left of the same row.
    final newPos = t.getTopLeft(find.text('新'));
    final oldPos = t.getTopLeft(find.text('旧'));
    expect(newPos.dy, oldPos.dy);
    expect(newPos.dx, lessThan(oldPos.dx));
    expect(find.text('1×1 块 · 52 钉 · 13.2×13.2 cm'), findsNWidgets(2));
    await tearDownApp(t);
  });

  testWidgets('missing thumbnail shows placeholder', (t) async {
    final id = await create(t, '小猫');
    File(p.join(store.projectDir(id).path, 'thumb.png')).deleteSync();
    await pumpApp(t);
    await settle(t);
    expect(find.byKey(const Key('thumb-placeholder')), findsOneWidget);
    expect(t.takeException(), isNull);
    await tearDownApp(t);
  });

  testWidgets('rename via dialog, empty name rejected', (t) async {
    final id = await create(t, '小猫');
    await pumpApp(t);
    await settle(t);
    await t.tap(find.byKey(Key('more-$id')));
    await t.pumpAndSettle();
    await t.tap(find.text('重命名'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '   ');
    await t.tap(find.text('确定'));
    await settle(t);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('名称不能为空，且不超过 40 个字'), findsOneWidget);
    await t.enterText(find.byType(TextField), '大熊猫');
    await t.tap(find.text('确定'));
    await settle(t);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('大熊猫'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('duplicate and delete', (t) async {
    final id = await create(t, '小猫');
    await pumpApp(t);
    await settle(t);
    await t.tap(find.byKey(Key('more-$id')));
    await t.pumpAndSettle();
    await t.tap(find.text('复制'));
    await settle(t);
    expect(find.text('小猫 副本'), findsOneWidget);

    final copy = (await t.runAsync(() => store.watchAll().first))!
        .firstWhere((s) => s.name == '小猫 副本')
        .id;
    Debouncer.instance.resetForTest();
    await t.tap(find.byKey(Key('more-$copy')));
    await t.pumpAndSettle();
    await t.tap(find.text('删除'));
    await t.pumpAndSettle();
    expect(find.text('删除「小猫 副本」？此操作不可恢复。'), findsOneWidget);
    await t.tap(find.widgetWithText(TextButton, '删除'));
    await settle(t);
    expect(find.text('小猫 副本'), findsNothing);
    expect(find.text('小猫'), findsOneWidget);
    await tearDownApp(t);
  });
}
