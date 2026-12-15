import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/features/common/format.dart';

void main() {
  test('formatBoardSummary', () {
    expect(
        formatBoardSummary(
            board: BoardType.pegs52, cols: 2, rows: 2, pitchMm: 2.6, shrinkPct: 2.5),
        '2×2 块 · 52 钉 · 26.4×26.4 cm');
    expect(
        formatBoardSummary(
            board: BoardType.pegs104, cols: 3, rows: 1, pitchMm: 2.6, shrinkPct: 0),
        '3×1 块 · 104 钉 · 81.1×27.0 cm');
  });

  test('formatDate', () {
    expect(formatDate(DateTime(2026, 1, 5, 23)), '2026-01-05');
    expect(formatDate(DateTime(2026, 12, 15)), '2026-12-15');
  });

  test('paletteLabel', () {
    expect(paletteLabel('mard-221'), 'MARD 221');
    expect(paletteLabel('mard-291'), 'MARD 291');
  });

  test('formatThousands', () {
    expect(formatThousands(10816), '10,816');
    expect(formatThousands(999), '999');
    expect(formatThousands(1234567), '1,234,567');
    expect(formatThousands(0), '0');
  });
}
