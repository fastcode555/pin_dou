import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/features/export/pattern_png.dart';

void main() {
  const a1 = 0xFF102030;
  final palette = Palette('t', 'T', 2.6, [
    PaletteColor('A1', 'a', a1),
    PaletteColor('H7', 'b', 0xFFF0E0D0),
  ]);

  /// 52×52 with A1 at (0,0) and H7 at (1,0).
  BeadGrid board() => BeadGrid(52, 52, 't')
    ..set(0, 0, 1)
    ..set(1, 0, 2);

  Future<Uint8List> png(BeadGrid g, {GridRect? region, int cellPx = 32, bool mirrored = false, String? title}) =>
      renderPatternPng(
          grid: g,
          palette: palette,
          region: region ?? GridRect(0, 0, g.width, g.height),
          cellPx: cellPx,
          mirrored: mirrored,
          title: title);

  /// Decodes [render]'s PNG; returns its size and a pixel reader (ARGB).
  Future<(int, int, int Function(int x, int y))> decode(WidgetTester tester, Future<Uint8List> Function() render) async {
    final (w, h, data) = (await tester.runAsync(() async {
      final image = await decodeImageFromList(await render());
      final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final size = (image.width, image.height, data);
      image.dispose();
      return size;
    }))!;
    int at(int x, int y) {
      final i = (y * w + x) * 4;
      return data.getUint8(i + 3) << 24 | data.getUint8(i) << 16 | data.getUint8(i + 1) << 8 | data.getUint8(i + 2);
    }

    return (w, h, at);
  }

  testWidgets('board PNG is 32 px per cell plus margins and title', (tester) async {
    final (w, h, _) = await decode(tester, () => png(board(), title: '测试作品 · A1'));
    expect(w, 54 * 32);
    expect(h, 54 * 32 + 48);
  });

  testWidgets('cells are filled with their color', (tester) async {
    final (_, _, at) = await decode(tester, () => png(board()));
    // Cell (0,0) starts one cell in from the corner.
    expect(at(32 + 4, 32 + 4), a1);
  });

  testWidgets('mirrored PNG starts from the right', (tester) async {
    final (_, _, at) = await decode(tester, () => png(board(), mirrored: true));
    expect(at((1 + 51) * 32 + 4, 32 + 4), a1);
    expect(at(32 + 4, 32 + 4), isNot(a1));
  });

  testWidgets('a board region draws that board\'s cells', (tester) async {
    final g = BeadGrid(104, 52, 't')..set(52, 0, 1);
    final (w, _, at) = await decode(tester, () => png(g, region: const GridRect(52, 0, 52, 52)));
    expect(w, 54 * 32);
    expect(at(32 + 4, 32 + 4), a1);
  });

  testWidgets('codes are printed from 18 px per cell', (tester) async {
    // The test font draws glyphs as solid boxes, so a code covers the
    // middle of its cell in the text color.
    final (_, _, big) = await decode(tester, () => png(board(), cellPx: 18));
    expect(big(18 + 9, 18 + 9), isNot(a1));
    final (_, _, small) = await decode(tester, () => png(board(), cellPx: 17));
    expect(small(17 + 8, 17 + 8), a1);
  });

  test('whole-pattern PNG stays within 4096 px', () {
    expect(wholePatternCellPx(312, 312) * (312 + 2), lessThanOrEqualTo(maxPngSide));
    expect(wholePatternCellPx(52, 52), 40);
  });

  test('whole-pattern PNG leaves room for the title bar', () {
    final cell = wholePatternCellPx(312, 312);
    expect(cell * (312 + 2) + 48, lessThanOrEqualTo(maxPngSide));
  });
}
