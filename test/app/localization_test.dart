import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  testWidgets('material widgets speak Chinese', (t) async {
    final env = TestEnv();
    addTearDown(env.dispose);
    await t.pumpWidget(env.app());
    await t.pumpAndSettle();
    Debouncer.instance.resetForTest();
    await t.tap(find.byKey(const Key('new-project')));
    await t.pumpAndSettle();
    expect(find.byTooltip('返回'), findsOneWidget);
  });
}
