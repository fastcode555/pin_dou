import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
