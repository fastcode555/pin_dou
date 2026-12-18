import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/common/adaptive.dart';

void main() {
  Future<void> pumpAt(WidgetTester t, Size size, Widget child) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  }

  const probe = Key('probe');

  testWidgets('isWide from 840 logical pixels', (t) async {
    late bool wide;
    final w = Builder(builder: (c) {
      wide = isWide(c);
      return const SizedBox();
    });
    await pumpAt(t, const Size(839, 600), w);
    expect(wide, isFalse);
    await pumpAt(t, const Size(840, 600), w);
    expect(wide, isTrue);
  });

  testWidgets('ContentWidth holds content to 720, centred', (t) async {
    await pumpAt(t, const Size(1280, 800), const ContentWidth(child: SizedBox.expand(key: probe)));
    expect(t.getSize(find.byKey(probe)).width, 720);
    expect(t.getTopLeft(find.byKey(probe)).dx, 280);
    await pumpAt(t, const Size(400, 800), const ContentWidth(child: SizedBox.expand(key: probe)));
    expect(t.getSize(find.byKey(probe)).width, 400);
  });

  testWidgets('TwoPane gives the side panel 360 on the right', (t) async {
    await pumpAt(
        t, const Size(1280, 800), const TwoPane(main: SizedBox.expand(key: probe), side: SizedBox.expand(key: Key('side'))));
    expect(t.getSize(find.byKey(const Key('side'))).width, 360);
    expect(t.getTopLeft(find.byKey(const Key('side'))).dx, 920);
    expect(t.getSize(find.byKey(probe)).width, lessThan(920));
  });

  test('the projects grid gets more columns as the window widens', () {
    expect(projectGridColumns(400), 2);
    expect(projectGridColumns(1200), 5);
    expect(projectGridColumns(4000), 6);
  });
}
