import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/usage.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/features/export/pattern_image.dart';

void main() {
  const a1 = 0xFF102030, h7 = 0xFFF0E0D0, ink = 0xFF222222;
  final palette = Palette('t', 'T', 2.6, [
    PaletteColor('A1', 'a', a1),
    PaletteColor('H7', 'b', h7),
    PaletteColor('W', 'white', 0xFFFFFFFF),
  ]);

  /// 52×52 with A1 at (0,0) and H7 at (1,0).
  BeadGrid board() => BeadGrid(52, 52, 't')
    ..set(0, 0, 1)
    ..set(1, 0, 2);

  /// Renders, encodes as PNG and decodes again: size and an ARGB pixel reader.
  Future<(int, int, int Function(int x, int y))> render(
    WidgetTester tester,
    BeadGrid g, {
    Palette? p,
    GridRect? region,
    int cellPx = 32,
    bool mirrored = false,
    String? title,
    bool jpg = false,
    int numberEvery = 0,
  }) async {
    final (w, h, data) = (await tester.runAsync(() async {
      final image = await renderPatternImage(
          grid: g,
          palette: p ?? palette,
          region: region ?? GridRect(0, 0, g.width, g.height),
          cellPx: cellPx,
          mirrored: mirrored,
          numberEvery: numberEvery,
          title: title);
      final Uint8List bytes;
      try {
        bytes = jpg ? await encodeJpg(image) : await encodePng(image);
      } finally {
        image.dispose();
      }
      final decoded = await decodeImageFromList(bytes);
      final data = (await decoded.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final size = (decoded.width, decoded.height, data);
      decoded.dispose();
      return size;
    }))!;
    int at(int x, int y) {
      final i = (y * w + x) * 4;
      return data.getUint8(i + 3) << 24 | data.getUint8(i) << 16 | data.getUint8(i + 1) << 8 | data.getUint8(i + 2);
    }

    return (w, h, at);
  }

  /// Leftmost x in the legend (below the bottom ruler) where [argb] appears, or null.
  int? firstInLegend(int w, int h, int Function(int, int) at, int legendTop, int argb) {
    int? found;
    for (var y = legendTop; y < h; y++) {
      for (var x = 0; x < (found ?? w); x++) {
        if (at(x, y) == argb) found = x;
      }
    }
    return found;
  }

  testWidgets('the image is the grid with a one-cell ruler on each side, title on top, legend below', (tester) async {
    final (w, h, _) = await render(tester, board(), title: '测试作品 · A1');
    expect(w, 54 * 32);
    expect(h, greaterThan(54 * 32 + 48));
  });

  testWidgets('cells are filled with their color', (tester) async {
    final (_, _, at) = await render(tester, board());
    // Cell (0,0) starts one cell in from the corner.
    expect(at(32 + 4, 32 + 4), a1);
  });

  testWidgets('the margins are ruler bands with row and column numbers', (tester) async {
    final (_, _, at) = await render(tester, board());
    expect(at(2, 2), rulerArgb);
    // The test font draws glyphs as solid boxes: "1" covers the middle of its slot.
    expect(at(32 + 16, 16), ink);
    expect(at(16, 32 + 16), ink);
    expect(at(52 * 32 + 32 + 16, 32 + 16), ink, reason: 'right band');
    expect(at(32 + 16, 53 * 32 + 16), ink, reason: 'bottom band');
  });

  testWidgets('three-digit numbers stay inside their slot', (tester) async {
    final g = BeadGrid(104, 104, 't')..set(0, 0, 1);
    final (_, _, at) = await render(tester, g, cellPx: 20);
    // Between the slots of 100 and 101 there is ruler background.
    expect(at(20 + 100 * 20, 2), rulerArgb);
    expect(at(20 + 99 * 20 + 10, 10), ink);
  });

  group('numbering per board', () {
    // 104×2 at 20 px. Slot of column 53: the test font draws glyphs as solid
    // boxes, so a one-digit "1" leaves the slot's left edge bare while a
    // two-digit "53" covers it.
    const slot53 = 20 + 52 * 20;

    testWidgets('restarts from 1 at each board line', (tester) async {
      final (_, _, at) = await render(tester, BeadGrid(104, 2, 't'), cellPx: 20, numberEvery: 52);
      expect(at(slot53 + 10, 10), ink, reason: '"1" is drawn');
      expect(at(slot53 + 2, 10), rulerArgb, reason: 'one digit, not "53"');
    });

    testWidgets('runs on across boards when off', (tester) async {
      final (_, _, at) = await render(tester, BeadGrid(104, 2, 't'), cellPx: 20);
      expect(at(slot53 + 10, 10), ink);
      expect(at(slot53 + 5, 10), ink, reason: 'two digits: "53"');
    });

    testWidgets('rows restart too', (tester) async {
      final (_, _, at) = await render(tester, BeadGrid(2, 104, 't'), cellPx: 20, numberEvery: 52);
      expect(at(10, slot53 + 10), ink);
      expect(at(2, slot53 + 10), rulerArgb);
    });
  });

  testWidgets('mirrored image starts from the right', (tester) async {
    final (_, _, at) = await render(tester, board(), mirrored: true);
    expect(at((1 + 51) * 32 + 4, 32 + 4), a1);
    expect(at(32 + 4, 32 + 4), isNot(a1));
  });

  testWidgets('a board region draws that board\'s cells', (tester) async {
    final g = BeadGrid(104, 52, 't')..set(52, 0, 1);
    final (w, _, at) = await render(tester, g, region: const GridRect(52, 0, 52, 52));
    expect(w, 54 * 32);
    expect(at(32 + 4, 32 + 4), a1);
  });

  testWidgets('codes are printed from 18 px per cell', (tester) async {
    final (_, _, big) = await render(tester, board(), cellPx: 18);
    expect(big(18 + 9, 18 + 9), isNot(a1));
    final (_, _, small) = await render(tester, board(), cellPx: 17);
    expect(small(17 + 8, 17 + 8), a1);
  });

  testWidgets('the legend lists the most used color first', (tester) async {
    final g = BeadGrid(52, 52, 't')
      ..set(0, 0, 2)
      ..set(1, 0, 1)
      ..set(2, 0, 1);
    final (w, h, at) = await render(tester, g);
    final a = firstInLegend(w, h, at, 54 * 32, a1), b = firstInLegend(w, h, at, 54 * 32, h7);
    expect(a, isNotNull);
    expect(b, isNotNull);
    expect(a!, lessThan(b!));
  });

  testWidgets('a board lists only its own colors', (tester) async {
    final g = BeadGrid(104, 52, 't')
      ..set(0, 0, 1)
      ..set(52, 0, 2);
    final (w, h, at) = await render(tester, g, region: const GridRect(52, 0, 52, 52));
    expect(firstInLegend(w, h, at, 54 * 32, a1), isNull);
    expect(firstInLegend(w, h, at, 54 * 32, h7), isNotNull);
  });

  testWidgets('a white chip gets an outline', (tester) async {
    final g = BeadGrid(52, 52, 't')..set(0, 0, 3);
    final (w, h, at) = await render(tester, g);
    expect(firstInLegend(w, h, at, 54 * 32, chipOutlineArgb), isNotNull);
  });

  testWidgets('many colors wrap onto more legend rows', (tester) async {
    final many = Palette('m', 'M', 2.6, [
      for (var i = 0; i < 60; i++) PaletteColor('C$i', 'c', 0xFF000000 | (i * 4) << 16 | 0x40 << 8 | 0x80),
    ]);
    final one = BeadGrid(52, 52, 'm')..set(0, 0, 1);
    final all = BeadGrid(52, 52, 'm');
    for (var i = 0; i < 60; i++) {
      all.set(i % 52, i ~/ 52, i + 1);
    }
    final (_, h1, _) = await render(tester, one, p: many);
    final (w, h60, at) = await render(tester, all, p: many);
    expect(h60, greaterThan(h1));
    // The last color's chip is drawn, not cut off.
    expect(firstInLegend(w, h60, at, 54 * 32, many.colors[59].argb), isNotNull);
  });

  testWidgets('JPG is opaque white where nothing is drawn', (tester) async {
    final (w, h, at) = await render(tester, board(), jpg: true);
    expect(w, 54 * 32);
    final corner = at(w - 2, h - 2);
    expect((corner >> 16) & 0xFF, greaterThan(245));
    expect(corner & 0xFF, greaterThan(245));
  });

  test('JPG bytes start with the JPEG marker', () async {
    // Encoding a raw image needs no GPU: a 2×1 image built from pixels.
    final bytes = await encodeJpgRgba(Uint8List.fromList([255, 0, 0, 255, 0, 0, 0, 0]), 2, 1);
    expect(bytes.sublist(0, 2), [0xFF, 0xD8]);
  });

  test('the summary reads size / colors / beads', () {
    final rows = usageRows({1: 700, 2: 42}, palette);
    expect(patternSummary(50, 52, rows), '50×52 / 2色 / 共742颗');
    expect(patternSummary(104, 104, usageRows({1: 10816}, palette)), '104×104 / 1色 / 共10,816颗');
  });

  test('whole-pattern cells are 20–40 px within the pixel budget', () {
    expect(wholePatternCellPx(52, 52), 40);
    final c208 = wholePatternCellPx(208, 208);
    expect(c208, greaterThanOrEqualTo(18), reason: '4 boards of 104 still get codes');
    expect(c208 * c208 * 210 * 210, lessThanOrEqualTo(maxImagePixels));
    expect(wholePatternCellPx(208, 52) * 210, lessThanOrEqualTo(maxImageSide));
    final c624 = wholePatternCellPx(624, 624);
    expect(c624 * c624 * 626 * 626, lessThanOrEqualTo(maxImagePixels));
    expect(c624, greaterThanOrEqualTo(4));
  });

  test('9 boards of 104 still get codes, within the larger budget for codes', () {
    final c = wholePatternCellPx(312, 312);
    expect(c, codeCellPx);
    expect(c * c * 314 * 314, lessThanOrEqualTo(maxCodedImagePixels));
    expect(c * 314, lessThanOrEqualTo(maxImageSide));
  });

  test('patterns too large for codes keep the plain budget', () {
    final c = wholePatternCellPx(416, 416);
    expect(c, lessThan(codeCellPx));
    expect(c * c * 418 * 418, lessThanOrEqualTo(maxImagePixels));
    // Too long for codes on one side, though few pixels overall.
    expect(wholePatternCellPx(520, 52), lessThan(codeCellPx));
  });
}
