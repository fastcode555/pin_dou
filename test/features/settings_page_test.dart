import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/print_plan.dart';
import 'package:pin_dou/data/settings_repository.dart';

import 'package:pin_dou/features/common/candy/bead_logo.dart';
import 'package:pin_dou/features/common/candy/candy_group.dart';
import '../helpers/app_harness.dart';

void main() {
  late TestEnv env;
  late SettingsRepository repo;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
    repo = SettingsRepository(env.db);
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

  Future<void> openSettings(WidgetTester t) async {
    await t.pumpWidget(env.app());
    await settle(t);
    await tap(t, find.descendant(of: find.byType(NavigationBar), matching: find.text('设置')));
  }

  Future<AppSettings> stored(WidgetTester t) async => (await t.runAsync(() => repo.watch().first))!;

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
  }

  testWidgets('settings rows sit in candy groups', (t) async {
    await openSettings(t);
    expect(find.byType(CandyGroup), findsAtLeastNWidgets(3));
    expect(find.ancestor(of: find.text('钉距'), matching: find.byType(CandyGroup)), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('shows defaults', (t) async {
    await openSettings(t);
    expect(find.byKey(const Key('page-settings')), findsOneWidget);
    expect(find.text('MARD 221'), findsOneWidget);
    expect(find.text('52 钉'), findsOneWidget);
    expect(find.text('A4'), findsOneWidget);
    expect(find.text('2.60 mm'), findsOneWidget);
    expect(find.text('2.5%'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('calibrate pitch from measured length', (t) async {
    await openSettings(t);
    await tap(t, find.text('2.60 mm'));
    expect(find.textContaining('量一下 52 钉板'), findsOneWidget);
    await t.enterText(find.byType(TextField), '130.05');
    await tap(t, find.text('确定'));
    expect(find.byType(CandyDialog), findsNothing);
    expect(find.text('2.55 mm'), findsOneWidget);
    expect((await stored(t)).pitchMm, closeTo(2.55, 1e-9));

    await tap(t, find.text('2.55 mm'));
    await t.enterText(find.byType(TextField), '200');
    await tap(t, find.text('确定'));
    expect(find.text('数值超出范围，请重新测量'), findsOneWidget);
    expect(find.byType(CandyDialog), findsOneWidget);
    expect((await stored(t)).pitchMm, closeTo(2.55, 1e-9));
    await tearDownApp(t);
  });

  testWidgets('shrink rate accepts 0–10 only', (t) async {
    await openSettings(t);
    await tap(t, find.text('2.5%'));
    await t.enterText(find.byType(TextField), '12');
    await tap(t, find.text('确定'));
    expect(find.text('请输入 0–10 之间的数'), findsOneWidget);
    await t.enterText(find.byType(TextField), '3');
    await tap(t, find.text('确定'));
    expect(find.text('3.0%'), findsOneWidget);
    expect((await stored(t)).shrinkPct, 3);
    await tearDownApp(t);
  });

  testWidgets('change default palette, board and paper', (t) async {
    await openSettings(t);
    await tap(t, find.text('52 钉'));
    await tap(t, find.text('104 钉'));
    expect(find.text('104 钉'), findsOneWidget);

    await tap(t, find.text('A4'));
    await tap(t, find.text('A3'));
    expect(find.text('A3'), findsOneWidget);

    await tap(t, find.text('MARD 221'));
    await tap(t, find.text('MARD 291'));
    expect(find.text('MARD 291'), findsOneWidget);

    final s = await stored(t);
    expect(s.defaultBoard, BoardType.pegs104);
    expect(s.paper, Paper.a3);
    expect(s.defaultPaletteId, 'mard-291');
    await tearDownApp(t);
  });

  testWidgets('whole-image numbering restarts per board by default and can run on', (t) async {
    await openSettings(t);
    expect(find.text('整图坐标编号'), findsOneWidget);
    expect(find.text('每块板从 1 开始'), findsOneWidget);

    await tap(t, find.text('每块板从 1 开始'));
    await tap(t, find.text('整图连续递增'));
    expect(find.text('整图连续递增'), findsOneWidget);
    expect((await stored(t)).rulerNumbering, RulerNumbering.continuous);
    await tearDownApp(t);
  });

  testWidgets('about page shows license notice', (t) async {
    await openSettings(t);
    await t.scrollUntilVisible(find.text('关于'), 100,
        scrollable: find.descendant(of: find.byKey(const Key('page-settings')), matching: find.byType(Scrollable)));
    // Fully in view: the row's lower half may still sit behind the floating tab bar.
    await t.ensureVisible(find.text('关于'));
    await t.pumpAndSettle();
    await tap(t, find.text('关于'));
    expect(find.text('拼豆图纸'), findsOneWidget);
    expect(find.byType(BeadLogo), findsOneWidget);
    expect(find.textContaining('0.1.0'), findsOneWidget);
    expect(find.textContaining('HansBug/pindou-color-data'), findsOneWidget);
    await tearDownApp(t);
  });
}
