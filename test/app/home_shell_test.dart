import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:pin_dou/features/common/candy/pegboard_background.dart';
import 'package:pin_dou/features/import/import_page.dart';

import '../helpers/app_harness.dart';

void main() {
  testWidgets('shows three tabs and switches between them', (tester) async {
    final env = TestEnv();
    addTearDown(env.dispose);
    await tester.pumpWidget(env.app());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-projects')), findsOneWidget);
    expect(find.text('作品'), findsWidgets);
    expect(find.text('库存'), findsOneWidget);
    expect(find.text('设置'), findsOneWidget);

    await tester.tap(find.text('库存'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-inventory')), findsOneWidget);

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-settings')), findsOneWidget);
  });

  testWidgets('a wide window puts the tabs in a side rail', (tester) async {
    tester.setWindowSize(const Size(1280, 800));
    final env = TestEnv();
    addTearDown(env.dispose);
    await tester.pumpWidget(env.app());
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.text('库存'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-inventory')), findsOneWidget);
    // Settings content is held to a readable width, not stretched across the window.
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ListView).first).width, 720);
  });

  testWidgets('a narrow window keeps the bottom bar', (tester) async {
    tester.setWindowSize(const Size(400, 800));
    final env = TestEnv();
    addTearDown(env.dispose);
    await tester.pumpWidget(env.app());
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('startup work runs once after the first frame', (tester) async {
    var runs = 0;
    final env = TestEnv(startupTasks: () async => runs++);
    addTearDown(env.dispose);
    await tester.pumpWidget(env.app());
    await tester.pumpAndSettle();
    expect(runs, 1);
    await tester.tap(find.text('库存'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('作品').last);
    await tester.pumpAndSettle();
    expect(runs, 1, reason: 'switching tabs does not start it again');
  });

  testWidgets('the phone bar floats as a pill 16 px from the sides', (tester) async {
    tester.setWindowSize(const Size(400, 800));
    final env = TestEnv();
    addTearDown(env.dispose);
    await tester.pumpWidget(env.app());
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(bar.left, 16);
    expect(bar.right, 400 - 16);
    expect(bar.bottom, lessThan(800), reason: 'lifted off the bottom edge');
    // The selected tab is marked with a small candy-pink bead.
    expect(find.byKey(const Key('nav-bead')), findsOneWidget);
  });

  testWidgets('status bar icons are dark on the light pegboard, with or without an app bar', (tester) async {
    Debouncer.instance.resetForTest();
    final env = TestEnv();
    addTearDown(env.dispose);
    await tester.pumpWidget(env.app());
    await tester.pumpAndSettle();
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    await tester.tap(find.byKey(const Key('new-project')));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('the pill keeps its height under a status bar', (tester) async {
    tester.setWindowSize(const Size(400, 800));
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 24);
    final env = TestEnv();
    addTearDown(env.dispose);
    await tester.pumpWidget(env.app());
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(NavigationBar)).height, 64);
  });

  testWidgets('pages sit on the pegboard, tabs and pushed pages alike', (tester) async {
    Debouncer.instance.resetForTest();
    final env = TestEnv();
    addTearDown(env.dispose);
    await tester.pumpWidget(env.app());
    await tester.pumpAndSettle();
    expect(find.ancestor(of: find.byKey(const Key('page-projects')), matching: find.byType(PegboardBackground)),
        findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byKey(const Key('page-projects')));
    expect(Theme.of(tester.element(find.byKey(const Key('page-projects')))).scaffoldBackgroundColor,
        Colors.transparent);
    expect(scaffold.backgroundColor, isNull);

    await tester.tap(find.byKey(const Key('new-project')));
    await tester.pumpAndSettle();
    expect(find.ancestor(of: find.byType(ImportPage), matching: find.byType(PegboardBackground)), findsOneWidget);
  });
}
