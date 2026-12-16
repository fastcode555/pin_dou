import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/print_plan.dart';
import 'package:pin_dou/core/boards/sizing.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/features/export/pattern_pdf.dart';

void main() {
  final font = File('assets/fonts/DroidSansFallback.ttf').readAsBytesSync();
  final palette = Palette('t', 'T', 2.6, [
    PaletteColor('A1', 'a', 0xFF102030),
    PaletteColor('H7', 'b', 0xFFF0E0D0),
  ]);

  /// One A1 bead and one H7 bead at the top-left of every board but [skip].
  BeadGrid grid(BoardLayout l, {Set<String> skip = const {}}) {
    final g = BeadGrid(l.gridWidth, l.gridHeight, 't');
    for (final id in l.boardIds) {
      if (skip.contains(id)) continue;
      final r = l.rectOf(id);
      g.set(r.x, r.y, 1);
      g.set(r.x + 1, r.y, 2);
    }
    return g;
  }

  Future<String> pdf(BoardLayout l,
      {Paper paper = Paper.a4, BeadGrid? g, bool mirrored = false, String title = '测试作品'}) async {
    final bytes = await buildPatternPdf(PdfRequest(
      grid: g ?? grid(l),
      palette: palette,
      layout: l,
      paper: paper,
      pitchMm: defaultPitchMm,
      shrinkPct: defaultShrinkPct,
      mirrored: mirrored,
      title: title,
      cjkFont: Uint8List.fromList(font),
      compress: false,
    ));
    return latin1.decode(bytes);
  }

  int pages(String pdf) => RegExp(r'/Type\s*/Page(?![s\w])').allMatches(pdf).length;

  List<(double, double)> mediaBoxes(String pdf) => [
        for (final m in RegExp(r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]').allMatches(pdf))
          (double.parse(m.group(1)!), double.parse(m.group(2)!)),
      ];

  test('one page per board sheet plus thumbnail and usage', () async {
    final out = await pdf(BoardLayout(BoardType.pegs52, cols: 2, rows: 1));
    expect(out.startsWith('%PDF'), isTrue);
    expect(pages(out), 4);
  });

  test('pages are A4 in points', () async {
    final boxes = mediaBoxes(await pdf(BoardLayout(BoardType.pegs52, cols: 1, rows: 1)));
    expect(boxes, isNotEmpty);
    for (final (w, h) in boxes) {
      expect(w, closeTo(595.28, 0.01));
      expect(h, closeTo(841.89, 0.01));
    }
  });

  test('A3 puts a 104 board on one page', () async {
    final out = await pdf(BoardLayout(BoardType.pegs104, cols: 1, rows: 1), paper: Paper.a3);
    expect(pages(out), 3);
    for (final (w, h) in mediaBoxes(out)) {
      expect(w, closeTo(841.89, 0.01));
      expect(h, closeTo(1190.55, 0.01));
    }
  });

  test('a 3×3 project of 104 boards on A4 has 36 board pages', () async {
    final out = await pdf(BoardLayout(BoardType.pegs104, cols: 3, rows: 3));
    expect(pages(out), 36 + 1 + 1);
  });

  test('Chinese text embeds the bundled font', () async {
    final out = await pdf(BoardLayout(BoardType.pegs52, cols: 1, rows: 1));
    expect(out, contains('/FontFile2'));
  });

  test('empty boards get no pages', () async {
    final l = BoardLayout(BoardType.pegs52, cols: 2, rows: 1);
    expect(pages(await pdf(l, g: grid(l, skip: {'A2'}))), 3);
  });

  test('all text is filled: the overview board names are not left stroked', () async {
    // The pdf package writes a text render mode (Tr) only when it is not
    // fill and resets it only when a page starts, so one stroked string
    // turns every later string on the page into an outline.
    final out = await pdf(BoardLayout(BoardType.pegs52, cols: 2, rows: 1));
    expect(out, contains('[(A2)]TJ'));
    expect(RegExp(r'[1-7] Tr\b').hasMatch(out), isFalse);
  });

  test('names swap typographic marks for drawable look-alikes', () {
    bool drawable(int r) => r <= 0xFF || '「」皮卡丘第二版'.runes.contains(r);
    expect(pdfTitle('“皮卡丘”——第二版🐱★…‘a’•', drawable), "「皮卡丘」--第二版...'a'·");
    expect(pdfTitle('🐱★', drawable), '拼豆图纸');
  });

  test('a name typed with a Chinese keyboard prints without boxes', () async {
    final missing = <String>[];
    await runZoned(() async {
      await pdf(BoardLayout(BoardType.pegs52, cols: 1, rows: 1), title: '“皮卡丘”——第二版🐱★…‘a’•');
    }, zoneSpecification: ZoneSpecification(print: (self, parent, zone, line) {
      if (line.contains('Unable to find a font')) missing.add(line);
    }));
    expect(missing, isEmpty);
  });

  test('every character has a glyph in Helvetica or the bundled font', () async {
    final missing = <String>[];
    await runZoned(() async {
      // A4 splits a 104 board (join notes), A2 is empty (empty-board note),
      // mirrored adds its label; an empty pattern takes the empty usage text.
      final l = BoardLayout(BoardType.pegs104, cols: 2, rows: 1);
      await pdf(l, g: grid(l, skip: {'A2'}), mirrored: true);
      await pdf(l, g: BeadGrid(l.gridWidth, l.gridHeight, 't'));
    }, zoneSpecification: ZoneSpecification(print: (self, parent, zone, line) {
      if (line.contains('Unable to find a font')) missing.add(line);
    }));
    expect(missing, isEmpty);
  });
}
