import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/common/candy/bead_logo.dart';
import 'package:pin_dou/features/common/candy/candy_button.dart';
import 'package:pin_dou/features/common/candy/bead_art.dart';
import 'package:pin_dou/features/common/candy/candy_card.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/features/common/candy/candy_group.dart';
import 'package:pin_dou/features/common/candy/pegboard_background.dart';
import 'package:pin_dou/res/colours.dart';

/// [c] as 0xAARRGGBB.
int argb(Color c) =>
    (c.a * 255).round() << 24 | (c.r * 255).round() << 16 | (c.g * 255).round() << 8 | (c.b * 255).round();

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

/// ARGB of the pixel at ([x], [y]) of what [finder] paints.
Future<int Function(int, int)> pixels(WidgetTester t, Finder finder) async {
  final boundary =
      t.renderObject<RenderRepaintBoundary>(find.ancestor(of: finder, matching: find.byType(RepaintBoundary)).first);
  final (w, data) = (await t.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final w = image.width;
    image.dispose();
    return (w, bytes);
  }))!;
  return (x, y) {
    final i = (y * w + x) * 4;
    return data.getUint8(i + 3) << 24 | data.getUint8(i) << 16 | data.getUint8(i + 1) << 8 | data.getUint8(i + 2);
  };
}

void main() {
  // Candy taps are debounced across the app (500 ms of wall-clock time).
  setUp(Debouncer.instance.resetForTest);

  testWidgets('CandyButton sinks while pressed and calls back', (t) async {
    var taps = 0;
    await t.pumpWidget(wrap(CandyButton(onPressed: () => taps++, child: const Text('开始'))));
    final up = t.getTopLeft(find.text('开始'));
    final g = await t.startGesture(t.getCenter(find.text('开始')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 120));
    expect(t.getTopLeft(find.text('开始')).dy, greaterThan(up.dy));
    await g.up();
    await t.pumpAndSettle();
    expect(taps, 1);
    expect(t.getTopLeft(find.text('开始')).dy, up.dy);
  });

  testWidgets('disabled CandyButton ignores taps and stays at least 48 high', (t) async {
    await t.pumpWidget(wrap(const CandyButton(onPressed: null, child: Text('开始'))));
    final up = t.getTopLeft(find.text('开始'));
    await t.startGesture(t.getCenter(find.text('开始')));
    await t.pump(const Duration(milliseconds: 120));
    expect(t.getTopLeft(find.text('开始')).dy, up.dy, reason: 'a disabled button does not sink');
    expect(t.getSize(find.byType(CandyButton)).height, greaterThanOrEqualTo(48));
  });

  testWidgets('expanded CandyButton fills the width', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(
        body: SizedBox(width: 300, child: CandyButton(onPressed: () {}, expand: true, child: const Text('开始'))))));
    expect(t.getSize(find.byType(CandyButton)).width, 300);
  });

  testWidgets('CandyButton keeps its own height where it may grow, as in a bottom bar', (t) async {
    for (final expand in [false, true]) {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(bottomNavigationBar: CandyButton(expand: expand, onPressed: () {}, child: const Text('下一步'))),
      ));
      expect(t.getSize(find.byType(CandyButton)).height, lessThan(60), reason: 'expand: $expand');
    }
  });

  testWidgets('a tappable CandyCard sinks while pressed', (t) async {
    var taps = 0;
    await t.pumpWidget(wrap(CandyCard(onTap: () => taps++, child: const Text('卡片'))));
    final up = t.getTopLeft(find.text('卡片'));
    final g = await t.startGesture(t.getCenter(find.text('卡片')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 120));
    expect(t.getTopLeft(find.text('卡片')).dy, greaterThan(up.dy));
    await g.up();
    await t.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('PegboardBackground paints cream with dots', (t) async {
    await t.pumpWidget(const MaterialApp(
        home: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
                child: SizedBox(width: 56, height: 56, child: PegboardBackground(child: SizedBox.expand()))))));
    final at = await pixels(t, find.byType(PegboardBackground));
    expect(at(3, 3), argb(Colours.bg));
    expect(at(7, 7), argb(Colours.dot), reason: 'a dot every 14 px, centred in its tile');
  });

  testWidgets('BeadLogo is nine beads in the candy colours', (t) async {
    await t.pumpWidget(const MaterialApp(home: Center(child: RepaintBoundary(child: BeadLogo(size: 30)))));
    final at = await pixels(t, find.byType(BeadLogo));
    // Bead centres sit at 5, 15, 25; holes are cream, so probe just off-centre.
    expect(at(5, 2), argb(Colours.brandSoft));
    expect(at(15, 2), argb(Colours.candyYellow));
    expect(at(25, 2), argb(Colours.candyMint));
    expect(at(5, 12), argb(Colours.candySky));
  });

  testWidgets('CandyGroup puts a divider between rows and shows its title', (t) async {
    await t.pumpWidget(wrap(const CandyGroup(title: '默认', children: [Text('a'), Text('b'), Text('c')])));
    expect(find.text('默认'), findsOneWidget);
    expect(find.byType(Divider), findsNWidgets(2));
    expect(find.byType(CandyCard), findsOneWidget);
  });

  testWidgets('CandyDialog: a bead row, the title, the content and equal candy buttons', (t) async {
    await t.pumpWidget(wrap(CandyDialog(
      title: '删除作品',
      content: const Text('此操作不可恢复。'),
      actions: [
        CandyButton(style: CandyButtonStyle.secondary, onPressed: () {}, child: const Text('取消')),
        CandyButton(style: CandyButtonStyle.danger, onPressed: () {}, child: const Text('删除')),
      ],
    )));
    expect(find.text('删除作品'), findsOneWidget);
    expect(find.text('此操作不可恢复。'), findsOneWidget);
    expect(find.descendant(of: find.byType(CandyDialog), matching: find.byType(BeadDot)), findsNWidgets(3));
    final buttons = find.byType(CandyButton);
    expect(t.getSize(buttons.first).width, t.getSize(buttons.last).width);
    expect(t.getSize(buttons.first).width, greaterThan(100), reason: 'the buttons share the row');
  });
}
