import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/grid/grid_raster.dart' show placedArgb;
import 'package:pin_dou/features/common/candy/bead_art.dart';
import 'package:pin_dou/features/common/thumbnail.dart';
import 'package:pin_dou/res/colours.dart';

int argb(Color c) =>
    (c.a * 255).round() << 24 | (c.r * 255).round() << 16 | (c.g * 255).round() << 8 | (c.b * 255).round();

void main() {
  const a1 = 0xFF3070D0;
  final palette = Palette('t', 'T', 2.6, [PaletteColor('A1', 'a', a1)]);

  /// Width and an ARGB reader of [image], which is disposed.
  Future<(int, int Function(int, int))> read(ui.Image image) async {
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final w = image.width;
    image.dispose();
    return (
      w,
      (int x, int y) {
        final i = (y * w + x) * 4;
        return data.getUint8(i + 3) << 24 | data.getUint8(i) << 16 | data.getUint8(i + 1) << 8 | data.getUint8(i + 2);
      }
    );
  }

  testWidgets('a bead is a round dot with a darker hole; an empty cell is a faint dot', (t) async {
    final g = BeadGrid(2, 1, 't')..set(0, 0, 1);
    final (w, px) = (await t.runAsync(() async => read(await renderBeadImage(g, palette, cellPx: 40))))!;
    expect(w, 80);
    expect(px(20, 4), a1, reason: 'inside the bead, near its top');
    expect(px(20, 20), isNot(a1), reason: 'the hole is darker');
    expect(px(1, 1), argb(Colours.card), reason: 'corners are outside the round bead');
    expect(px(60, 20), argb(Colours.dot), reason: 'an empty peg');
    expect(px(60, 4), argb(Colours.card));
  });

  testWidgets('placed beads are drawn faded', (t) async {
    final g = BeadGrid(2, 1, 't')
      ..set(0, 0, 1)
      ..set(1, 0, 1);
    final (_, px) = (await t.runAsync(
        () async => read(await renderBeadImage(g, palette, cellPx: 40, placed: (local) => local == 1))))!;
    expect(px(20, 4), a1);
    expect(px(60, 4), placedArgb(a1));
  });

  testWidgets('tiny cells fall back to full squares', (t) async {
    final g = BeadGrid(2, 1, 't')..set(0, 0, 1);
    final (_, px) = (await t.runAsync(() async => read(await renderBeadImage(g, palette, cellPx: 3))))!;
    expect(px(0, 0), a1);
    expect(px(1, 1), a1);
    expect(px(4, 1), argb(Colours.card), reason: 'no dot for an empty cell this small');
  });

  testWidgets('a region draws only its own cells', (t) async {
    final g = BeadGrid(2, 1, 't')..set(1, 0, 1);
    final (w, px) = (await t.runAsync(
        () async => read(await renderBeadImage(g, palette, region: const GridRect(1, 0, 1, 1), cellPx: 40))))!;
    expect(w, 40);
    expect(px(20, 4), a1);
  });

  testWidgets('a small grid is painted directly', (t) async {
    final g = BeadGrid(52, 52, 't')..set(0, 0, 1);
    await t.pumpWidget(MaterialApp(home: SizedBox(width: 200, height: 200, child: BeadArtView(grid: g, palette: palette))));
    expect(find.byType(RawImage), findsNothing);
    expect(find.descendant(of: find.byType(BeadArtView), matching: find.byType(CustomPaint)), findsWidgets);
  });

  testWidgets('a 312×312 grid is drawn from a cached image', (t) async {
    final g = BeadGrid(312, 312, 't')..set(0, 0, 1);
    await t.pumpWidget(MaterialApp(home: SizedBox(width: 300, height: 300, child: BeadArtView(grid: g, palette: palette))));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(find.byType(RawImage), findsOneWidget);
  });

  testWidgets('a new placed function with the same placedKey does not redraw', (t) async {
    final g = BeadGrid(312, 312, 't')..set(0, 0, 1);
    var first = 0, second = 0;
    Widget view(bool Function(int) placed) => MaterialApp(
        home: SizedBox(
            width: 300, height: 300, child: BeadArtView(grid: g, palette: palette, placed: placed, placedKey: 'k')));
    await t.pumpWidget(view((_) => first++ < 0));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pumpWidget(view((_) => second++ < 0));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(first, greaterThan(0));
    expect(second, 0, reason: 'same key, same picture');
    expect(find.byType(RawImage), findsOneWidget);
  });

  testWidgets('thumbnailPng draws beads about 320 px wide', (t) async {
    final g = BeadGrid(10, 10, 't')..set(0, 0, 1);
    final (w, px) = (await t.runAsync(() async {
      final Uint8List png = await thumbnailPng(g, palette);
      final codec = await ui.instantiateImageCodec(png);
      return read((await codec.getNextFrame()).image);
    }))!;
    expect(w, 320);
    expect(px(1, 1), argb(Colours.card), reason: 'outside the first bead');
    expect(px(16, 2), a1, reason: 'inside the first bead');
  });

  testWidgets('a large grid thumbnail stays at most 640 px', (t) async {
    final g = BeadGrid(312, 208, 't')..set(0, 0, 1);
    final (w, _) = (await t.runAsync(() async {
      final codec = await ui.instantiateImageCodec(await thumbnailPng(g, palette));
      return read((await codec.getNextFrame()).image);
    }))!;
    expect(w, inInclusiveRange(320, 640));
  });
}
