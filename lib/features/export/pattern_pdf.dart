import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/boards/board_layout.dart';
import '../../core/boards/print_plan.dart';
import '../../core/boards/print_sheets.dart';
import '../../core/boards/usage.dart';
import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../common/format.dart';

/// Everything a pattern PDF is made from. Plain data, so the PDF can be
/// built on another isolate.
class PdfRequest {
  final BeadGrid grid;
  final Palette palette;
  final BoardLayout layout;
  final Paper paper;
  final double pitchMm;
  final double shrinkPct;
  final bool mirrored;

  /// The project's name.
  final String title;

  /// TrueType font with the Chinese glyphs (assets/fonts/DroidSansFallback.ttf);
  /// Latin text and codes use the built-in Helvetica.
  final Uint8List cjkFont;

  /// False writes readable content streams (tests).
  final bool compress;

  const PdfRequest({
    required this.grid,
    required this.palette,
    required this.layout,
    required this.paper,
    required this.pitchMm,
    required this.shrinkPct,
    required this.mirrored,
    required this.title,
    required this.cjkFont,
    this.compress = true,
  });
}

const double _mm = PdfPageFormat.mm;
const _ink = PdfColor.fromInt(0xFF222222);
const _inkSub = PdfColor.fromInt(0xFF8A8A8A);
const _cellLine = PdfColor.fromInt(0xFFBBBBBB);
const _majorLine = PdfColor.fromInt(0xFF333333);
const _joinLine = PdfColor.fromInt(0xFFD9363E);

/// Marks Chinese keyboards type that neither PDF font has, with look-alikes they do.
const _lookAlikes = {
  0x201C: '「', 0x201D: '」', 0x2018: "'", 0x2019: "'", //
  0x2014: '-', 0x2013: '-', 0x2026: '...', 0x2022: '·',
};

/// The project name as the PDF fonts can draw it: [_lookAlikes] swapped in and any other
/// character [drawable] rejects (emoji, symbols) left out, so no page shows empty boxes;
/// 拼豆图纸 when nothing is left.
String pdfTitle(String title, bool Function(int rune) drawable) {
  final b = StringBuffer();
  for (final c in title.runes) {
    final swap = _lookAlikes[c];
    if (swap != null) {
      b.write(swap);
    } else if (drawable(c)) {
      b.writeCharCode(c);
    }
  }
  final t = b.toString().trim();
  return t.isEmpty ? '拼豆图纸' : t;
}

/// The print-ready PDF (spec 8.2): one 1:1 page per board or board part with
/// the 10 cm ruler, then an overview of the whole pattern, then the usage
/// list. Boards without beads get no page.
Future<Uint8List> buildPatternPdf(PdfRequest r) async {
  final fonts = _Fonts(pw.Font.helvetica(), pw.Font.helveticaBold(), pw.Font.ttf(ByteData.sublistView(r.cjkFont)));
  final cjkGlyphs = TtfParser(ByteData.sublistView(r.cjkFont)).charToGlyphIndexMap;
  bool drawable(int c) => (c >= 0x20 && c < 0x7F) || (c >= 0xA0 && c <= 0xFF) || cjkGlyphs.containsKey(c);
  final title = pdfTitle(r.title, drawable);
  final doc = pw.Document(
    compress: r.compress,
    title: r.title,
    creator: '拼豆图纸',
    theme: pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold, fontFallback: [fonts.cjk]),
  );
  final format = PdfPageFormat(r.paper.widthMm * _mm, r.paper.heightMm * _mm);
  final empty = emptyBoards(r.grid, r.layout);
  for (final sheet in planSheets(r.layout, r.paper, pitchMm: r.pitchMm, mirrored: r.mirrored, skip: empty)) {
    doc.addPage(pw.Page(
      pageFormat: format,
      margin: pw.EdgeInsets.zero,
      build: (context) => _sheetPage(context, r, title, sheet, fonts),
    ));
  }
  doc.addPage(pw.Page(
    pageFormat: format,
    margin: pw.EdgeInsets.zero,
    build: (context) => _overviewPage(context, r, empty, fonts),
  ));
  _addUsagePages(doc, format, r);
  return doc.save();
}

class _Fonts {
  final pw.Font regular;
  final pw.Font bold;
  final pw.Font cjk;

  const _Fonts(this.regular, this.bold, this.cjk);
}

pw.TextStyle _text(double size, {bool bold = false, PdfColor color = _ink}) =>
    pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: color);

bool _darkText(int argb) => 0.299 * ((argb >> 16) & 0xFF) + 0.587 * ((argb >> 8) & 0xFF) + 0.114 * (argb & 0xFF) > 150;

pw.Widget _footer(pw.Context context) => pw.Text('第 ${context.pageNumber} / ${context.pagesCount} 页', style: _text(8, color: _inkSub));

pw.Widget _page(PdfRequest r, List<pw.Widget> children) => pw.SizedBox(
      width: r.paper.widthMm * _mm,
      height: r.paper.heightMm * _mm,
      child: pw.Stack(children: children),
    );

// ---------------------------------------------------------------- board pages

pw.Widget _sheetPage(pw.Context context, PdfRequest r, String title, PrintSheet s, _Fonts fonts) {
  final margin = printMarginMm * _mm;
  final cell = s.cellMm * _mm;
  final helvetica = fonts.regular.getFont(context);
  final joins = [
    if (s.joinsLeft) '左边接 ${s.partLabel(s.part - 1)}',
    if (s.joinsRight) '右边接 ${s.partLabel(s.part + 1)}',
    if (s.joinsAbove) '上边接 ${s.partLabel(s.part - s.partsX)}',
    if (s.joinsBelow) '下边接 ${s.partLabel(s.part + s.partsX)}',
  ];
  return _page(r, [
    pw.Positioned(
      left: margin,
      top: margin,
      child: pw.SizedBox(
        width: (r.paper.widthMm - 2 * printMarginMm) * _mm,
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('$title · ${s.label}${r.mirrored ? ' · 镜像' : ''}', style: _text(10, bold: true)),
          pw.Text('请以 100% 实际大小打印（不要缩放或「适合页面」）', style: _text(8, color: _inkSub)),
        ]),
      ),
    ),
    pw.Positioned(
      left: margin,
      top: margin + 8 * _mm,
      child: pw.CustomPaint(
          size: const PdfPoint(110 * _mm, 9 * _mm), painter: (canvas, size) => _paintRuler(canvas, size, helvetica)),
    ),
    pw.Positioned(
      left: s.leftMm * _mm,
      top: s.topMm * _mm,
      child: pw.CustomPaint(
        size: PdfPoint(s.columns * cell, s.rows * cell),
        painter: (canvas, size) => _paintSheet(canvas, size, r, s, helvetica),
      ),
    ),
    if (joins.isNotEmpty)
      pw.Positioned(
        left: s.leftMm * _mm,
        top: s.topMm * _mm + s.rows * cell + 8 * _mm,
        child: pw.Text('拼接：${joins.join('；')}（沿红色虚线对齐）', style: _text(8)),
      ),
    pw.Positioned(left: margin, bottom: 5 * _mm, child: _footer(context)),
  ]);
}

/// 10 cm with millimetre ticks, hanging from the top edge of [size].
void _paintRuler(PdfGraphics canvas, PdfPoint size, PdfFont font) {
  final top = size.y;
  canvas
    ..setStrokeColor(_ink)
    ..setLineWidth(0.15 * _mm)
    ..moveTo(0, top)
    ..lineTo(100 * _mm, top);
  for (var mm = 0; mm <= 100; mm++) {
    final length = mm % 10 == 0 ? 3.5 : (mm % 5 == 0 ? 2.5 : 1.5);
    canvas
      ..moveTo(mm * _mm, top)
      ..lineTo(mm * _mm, top - length * _mm);
  }
  canvas
    ..strokePath()
    ..setFillColor(_ink);
  const size6 = 6.0;
  final baseline = top - 3.5 * _mm - size6;
  for (var cm = 0; cm <= 10; cm++) {
    final label = '$cm';
    final width = font.stringMetrics(label).advanceWidth * size6;
    canvas.drawString(font, size6, label, cm * 10 * _mm - width / 2, baseline);
  }
  canvas.drawString(font, size6, 'cm', 102 * _mm, baseline);
}

/// The page's cells, codes and lines; origin at the grid's bottom-left.
void _paintSheet(PdfGraphics canvas, PdfPoint size, PdfRequest r, PrintSheet s, PdfFont font) {
  final cell = s.cellMm * _mm;
  final top = size.y, right = size.x;
  final g = r.grid;

  // Cells of each value, as positions on this page.
  final byValue = <int, List<int>>{};
  for (var row = 0; row < s.rows; row++) {
    final y = s.sourceY(row);
    for (var column = 0; column < s.columns; column++) {
      final v = g.at(s.sourceX(column), y);
      if (v != 0) (byValue[v] ??= []).add(row * s.columns + column);
    }
  }

  for (final MapEntry(key: v, value: cells) in byValue.entries) {
    canvas.setFillColor(PdfColor.fromInt(r.palette.colors[v - 1].argb));
    for (final i in cells) {
      canvas.drawRect((i % s.columns) * cell, top - (i ~/ s.columns + 1) * cell, cell, cell);
    }
    canvas.fillPath();
  }

  for (final MapEntry(key: v, value: cells) in byValue.entries) {
    final color = r.palette.colors[v - 1];
    final em = font.stringMetrics(color.code).advanceWidth;
    final fontSize = math.min(cell * 0.36, em == 0 ? cell : cell * 0.86 / em);
    final width = em * fontSize;
    canvas.setFillColor(_darkText(color.argb) ? _ink : PdfColors.white);
    for (final i in cells) {
      final x = (i % s.columns) * cell + (cell - width) / 2;
      final y = top - (i ~/ s.columns + 0.5) * cell - fontSize * 0.35;
      canvas.drawString(font, fontSize, color.code, x, y);
    }
  }

  void lines(bool Function(int b) pick) {
    for (var b = 0; b <= s.columns; b++) {
      if (pick(b) == s.boldColumnLine(b)) continue;
      canvas
        ..moveTo(b * cell, 0)
        ..lineTo(b * cell, top);
    }
    for (var b = 0; b <= s.rows; b++) {
      if (pick(b) == s.boldRowLine(b)) continue;
      canvas
        ..moveTo(0, top - b * cell)
        ..lineTo(right, top - b * cell);
    }
  }

  // Thin lines everywhere but the 13-cell lines, then the 13-cell lines.
  canvas
    ..setStrokeColor(_cellLine)
    ..setLineWidth(0.1 * _mm);
  lines((_) => true);
  canvas
    ..strokePath()
    ..setStrokeColor(_majorLine)
    ..setLineWidth(0.35 * _mm);
  lines((_) => false);
  canvas.strokePath();

  // Board edges in black; edges that continue on another page get a red
  // dashed line along the edge that runs on into the margin, to line the
  // pages up.
  canvas
    ..setStrokeColor(PdfColors.black)
    ..setLineWidth(0.5 * _mm);
  if (!s.joinsLeft) canvas..moveTo(0, 0)..lineTo(0, top);
  if (!s.joinsRight) canvas..moveTo(right, 0)..lineTo(right, top);
  if (!s.joinsBelow) canvas..moveTo(0, 0)..lineTo(right, 0);
  if (!s.joinsAbove) canvas..moveTo(0, top)..lineTo(right, top);
  canvas.strokePath();

  final reach = 6 * _mm;
  canvas
    ..setStrokeColor(_joinLine)
    ..setLineWidth(0.3 * _mm)
    ..setLineDashPattern([2 * _mm, 1.5 * _mm]);
  void vertical(double x) => canvas
    ..moveTo(x, -reach)
    ..lineTo(x, top + reach);
  void horizontal(double y) => canvas
    ..moveTo(-reach, y)
    ..lineTo(right + reach, y);
  if (s.joinsLeft) vertical(0);
  if (s.joinsRight) vertical(right);
  if (s.joinsBelow) horizontal(0);
  if (s.joinsAbove) horizontal(top);
  canvas
    ..strokePath()
    ..setLineDashPattern();
}

// ------------------------------------------------------------------- overview

pw.Widget _overviewPage(pw.Context context, PdfRequest r, Set<String> empty, _Fonts fonts) {
  final margin = printMarginMm * _mm;
  final g = r.grid, layout = r.layout;
  final availableWidth = (r.paper.widthMm - 2 * printMarginMm) * _mm;
  final availableHeight = (r.paper.heightMm - 2 * printMarginMm - 30) * _mm;
  final cell = math.min(availableWidth / g.width, availableHeight / g.height);
  final summary = formatBoardSummary(
      board: layout.type, cols: layout.cols, rows: layout.rows, pitchMm: r.pitchMm, shrinkPct: r.shrinkPct);
  final emptyIds = [for (final id in layout.boardIds) if (empty.contains(id)) id];
  return _page(r, [
    pw.Positioned(
      left: margin,
      top: margin,
      child: pw.Text('全图 · $summary${r.mirrored ? ' · 镜像' : ''}', style: _text(12, bold: true)),
    ),
    pw.Positioned(
      left: margin + (availableWidth - g.width * cell) / 2,
      top: margin + 12 * _mm,
      child: pw.CustomPaint(
        size: PdfPoint(g.width * cell, g.height * cell),
        painter: (canvas, size) => _paintOverview(canvas, size, r, cell, fonts.bold.getFont(context)),
      ),
    ),
    if (emptyIds.isNotEmpty)
      pw.Positioned(
        left: margin,
        top: margin + 12 * _mm + g.height * cell + 4 * _mm,
        child: pw.Text('空板（未打印）：${emptyIds.join('、')}', style: _text(9)),
      ),
    pw.Positioned(left: margin, bottom: 5 * _mm, child: _footer(context)),
  ]);
}

void _paintOverview(PdfGraphics canvas, PdfPoint size, PdfRequest r, double cell, PdfFont font) {
  final g = r.grid, layout = r.layout, pegs = layout.type.pegs;
  final top = size.y;
  int sourceX(int x) => r.mirrored ? g.width - 1 - x : x;

  // Runs of one value along each printed row, filled one color at a time.
  final runs = <int, List<(int, int, int)>>{};
  for (var y = 0; y < g.height; y++) {
    var x = 0;
    while (x < g.width) {
      final v = g.at(sourceX(x), y);
      var end = x + 1;
      while (end < g.width && g.at(sourceX(end), y) == v) {
        end++;
      }
      if (v != 0) (runs[v] ??= []).add((x, y, end - x));
      x = end;
    }
  }
  for (final MapEntry(key: v, value: list) in runs.entries) {
    canvas.setFillColor(PdfColor.fromInt(r.palette.colors[v - 1].argb));
    for (final (x, y, length) in list) {
      canvas.drawRect(x * cell, top - (y + 1) * cell, length * cell, cell);
    }
    canvas.fillPath();
  }

  canvas
    ..setStrokeColor(_majorLine)
    ..setLineWidth(0.6);
  for (var c = 0; c <= layout.cols; c++) {
    canvas
      ..moveTo(c * pegs * cell, 0)
      ..lineTo(c * pegs * cell, top);
  }
  for (var row = 0; row <= layout.rows; row++) {
    canvas
      ..moveTo(0, top - row * pegs * cell)
      ..lineTo(size.x, top - row * pegs * cell);
  }
  canvas.strokePath();

  // Board names where each board sits, as printed (mirrored, A1 is top-right),
  // on a pale tag so they read over any color. Text stays in fill mode: the
  // pdf package never resets a stroke render mode.
  final fontSize = math.min(pegs * cell * 0.28, 28.0);
  final pad = fontSize * 0.25;
  for (var row = 0; row < layout.rows; row++) {
    for (var col = 0; col < layout.cols; col++) {
      final id = boardId(row, col);
      final shown = r.mirrored ? layout.cols - 1 - col : col;
      final width = font.stringMetrics(id).advanceWidth * fontSize;
      final x = (shown + 0.5) * pegs * cell - width / 2;
      final y = top - (row + 0.5) * pegs * cell - fontSize * 0.35;
      canvas
        ..saveContext()
        ..setGraphicState(const PdfGraphicState(fillOpacity: 0.8))
        ..setFillColor(PdfColors.white)
        ..drawRRect(x - pad, y - pad, width + 2 * pad, fontSize * 0.72 + 2 * pad, pad, pad)
        ..fillPath()
        ..restoreContext()
        ..setFillColor(_ink)
        ..drawString(font, fontSize, id, x, y);
    }
  }
}

// ---------------------------------------------------------------- usage list

void _addUsagePages(pw.Document doc, PdfPageFormat format, PdfRequest r) {
  final rows = usageRows(r.grid.counts(), r.palette);
  final total = rows.fold(0, (n, row) => n + row.count);
  const perLine = 3;
  doc.addPage(pw.MultiPage(
    pageFormat: format,
    margin: const pw.EdgeInsets.all(printMarginMm * _mm),
    footer: (context) => pw.Padding(padding: const pw.EdgeInsets.only(top: 3 * _mm), child: _footer(context)),
    build: (context) => [
      pw.Text('用量清单 · 共 ${formatThousands(total)} 颗 · ${rows.length} 种颜色', style: _text(12, bold: true)),
      pw.SizedBox(height: 4 * _mm),
      if (rows.isEmpty) pw.Text('图纸里还没有豆子', style: _text(10, color: _inkSub)),
      for (var i = 0; i < rows.length; i += perLine)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 1.5 * _mm),
          child: pw.Row(children: [
            for (var j = i; j < i + perLine; j++)
              pw.Expanded(child: j < rows.length ? _usageEntry(rows[j]) : pw.SizedBox()),
          ]),
        ),
    ],
  ));
}

pw.Widget _usageEntry(UsageRow row) => pw.Row(children: [
      pw.Container(
        width: 5 * _mm,
        height: 5 * _mm,
        decoration: pw.BoxDecoration(
          color: PdfColor.fromInt(row.color.argb),
          border: pw.Border.all(color: _cellLine, width: 0.3),
        ),
      ),
      pw.SizedBox(width: 2 * _mm),
      pw.SizedBox(width: 14 * _mm, child: pw.Text(row.color.code, style: _text(10, bold: true))),
      pw.Text('×${formatThousands(row.count)}', style: _text(10)),
    ]);
