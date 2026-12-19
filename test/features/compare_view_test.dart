import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/features/generate/compare_view.dart';
import 'package:pin_dou/res/colours.dart';

int argb(Color c) =>
    (c.a * 255).round() << 24 | (c.r * 255).round() << 16 | (c.g * 255).round() << 8 | (c.b * 255).round();

const _red = 0xFFFF0000, _blue = 0xFF0000FF;

void main() {
  Future<ui.Image> solid(WidgetTester t, int color) async => (await t.runAsync(() {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 10, 10), Paint()..color = Color(color));
        return recorder.endRecording().toImage(10, 10);
      }))!;

  Widget view(ui.Image? pattern, {bool reveal = true, bool reduce = false}) => MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
            child: Center(
              child: RepaintBoundary(
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: CompareView(
                    original: null,
                    srcW: 10,
                    srcH: 10,
                    composition: const Composition(),
                    pattern: pattern,
                    gridW: 10,
                    gridH: 10,
                    maxHeight: 200,
                    reveal: reveal,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  /// ARGB at (x, y) of the compare view's last frame.
  Future<int Function(int, int)> pixels(WidgetTester t) async {
    final boundary = t.renderObject<RenderRepaintBoundary>(
        find.ancestor(of: find.byType(CompareView), matching: find.byType(RepaintBoundary)).first);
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

  // Probes on the pattern side (right of the middle divider), clear of the labels and the knob.
  const right = 160, top = 40, bottom = 185;

  testWidgets('the first result reveals row by row from the top', (t) async {
    final red = await solid(t, _red);
    await t.pumpWidget(view(null));
    await t.pumpWidget(view(red));
    await t.pump(const Duration(milliseconds: 100));
    var px = await pixels(t);
    expect(px(120, 10), _red, reason: 'the first row is already out');
    expect(px(right, bottom), argb(Colours.divider), reason: 'the bottom rows are not yet');
    await t.pump(const Duration(milliseconds: 600));
    px = await pixels(t);
    expect(px(right, bottom), _red);
    expect(t.binding.transientCallbackCount, 0);
  });

  testWidgets('regenerating fades instead of revealing', (t) async {
    final red = await solid(t, _red), blue = await solid(t, _blue);
    await t.pumpWidget(view(red));
    await t.pumpWidget(view(blue, reveal: false));
    await t.pump(const Duration(milliseconds: 75));
    var px = await pixels(t);
    expect(px(right, top), px(right, bottom), reason: 'the whole pattern at once');
    expect(px(right, bottom), isNot(_blue), reason: 'still fading in');
    await t.pump(const Duration(milliseconds: 100));
    px = await pixels(t);
    expect(px(right, bottom), _blue);
  });

  testWidgets('regenerating fades over the previous pattern, not from blank', (t) async {
    final red = await solid(t, _red), blue = await solid(t, _blue);
    await t.pumpWidget(view(red));
    await t.pumpWidget(view(blue, reveal: false));
    red.dispose(); // the page lets go of the old pattern as soon as the new one is in
    await t.pump(const Duration(milliseconds: 75));
    final px = (await pixels(t))(right, bottom);
    expect(px >> 16 & 0xFF, greaterThan(0x40), reason: 'the old red still shows under the fade');
    expect(px >> 8 & 0xFF, lessThan(0x10), reason: 'no grey background showing through');
    await t.pump(const Duration(milliseconds: 100));
    expect((await pixels(t))(right, bottom), _blue);
    expect(t.binding.transientCallbackCount, 0);
  });

  testWidgets('no animation when animations are disabled', (t) async {
    final red = await solid(t, _red);
    await t.pumpWidget(view(null, reduce: true));
    await t.pumpWidget(view(red, reduce: true));
    expect(t.binding.transientCallbackCount, 0);
    final px = await pixels(t);
    expect(px(right, bottom), _red);
  });
}
