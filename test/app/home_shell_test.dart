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
}
