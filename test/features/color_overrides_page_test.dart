import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/data/color_override_repository.dart';

import 'package:pin_dou/features/common/candy/bead_art.dart';
import 'package:pin_dou/features/common/candy/candy_group.dart';
import '../helpers/app_harness.dart';

void main() {
  late TestEnv env;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    Debouncer.instance.resetForTest();
    await t.tap(f);
    await settle(t);
  }

  /// Settings → 色值修正, scrolled into view first.
  Future<void> openOverrides(WidgetTester t) async {
    await t.scrollUntilVisible(find.text('色值修正'), 100,
        scrollable: find.descendant(of: find.byKey(const Key('page-settings')), matching: find.byType(Scrollable)));
    await t.ensureVisible(find.text('色值修正'));
    await t.pumpAndSettle();
    await tap(t, find.text('色值修正'));
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
  }

  testWidgets('add override, validate input, reset', (t) async {
    await t.pumpWidget(env.app());
    await settle(t);
    await tap(t, find.descendant(of: find.byType(NavigationBar), matching: find.text('设置')));
    await openOverrides(t);
    expect(find.text('还没有修正过的色号'), findsOneWidget);

    await tap(t, find.text('添加修正'));
    await t.enterText(find.byKey(const Key('override-code')), 'ZZ9');
    await t.enterText(find.byKey(const Key('override-hex')), '#FFD785');
    await tap(t, find.text('保存'));
    expect(find.text('没有这个色号'), findsOneWidget);

    await t.enterText(find.byKey(const Key('override-code')), 'a25');
    await t.enterText(find.byKey(const Key('override-hex')), '#12');
    await tap(t, find.text('保存'));
    expect(find.text('请输入 6 位十六进制颜色，如 #FFD785'), findsOneWidget);
    expect(find.byType(CandyDialog), findsOneWidget);

    await t.enterText(find.byKey(const Key('override-hex')), 'ffd785');
    await tap(t, find.text('保存'));
    expect(find.byType(CandyDialog), findsNothing);
    expect(find.text('A25'), findsOneWidget);
    expect(find.text('#FFD785'), findsOneWidget);

    await tap(t, find.byKey(const Key('reset-A25')));
    expect(find.text('A25'), findsNothing);
    expect(find.text('还没有修正过的色号'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('overrides are per palette', (t) async {
    await t.runAsync(() => ColorOverrideRepository(env.db).set('mard-291', 'A1', '#000000'));
    await t.pumpWidget(env.app());
    await settle(t);
    await tap(t, find.descendant(of: find.byType(NavigationBar), matching: find.text('设置')));
    await openOverrides(t);
    expect(find.text('A1'), findsNothing);
    await tap(t, find.text('MARD 291'));
    expect(find.text('A1'), findsOneWidget);
    expect(find.ancestor(of: find.text('A1'), matching: find.byType(CandyGroup)), findsOneWidget);
    expect(find.byType(BeadDot), findsNWidgets(2), reason: 'the original and the corrected color');
    expect(find.text('#000000'), findsOneWidget);
    await tearDownApp(t);
  });
}
