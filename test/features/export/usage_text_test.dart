import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/sizing.dart';
import 'package:pin_dou/core/boards/usage.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/features/common/format.dart';
import 'package:pin_dou/features/export/usage_text.dart';

void main() {
  final palette = Palette('t', 'T', 2.6, [
    PaletteColor('A1', 'a', 0xFF102030),
    PaletteColor('H7', 'b', 0xFFF0E0D0),
  ]);
  final summary = formatBoardSummary(
      board: BoardType.pegs52, cols: 2, rows: 1, pitchMm: defaultPitchMm, shrinkPct: defaultShrinkPct);

  test('usage text lists colors by count', () {
    final lines = usageText(title: '测试作品', boardSummary: summary, rows: usageRows({1: 3, 0: 5}, palette)).split('\n');
    expect(lines[0], '测试作品');
    expect(lines[1], startsWith('2×1 块 · 52 钉 · '));
    expect(lines[1], endsWith(' · 共 8 颗 · 2 种颜色'));
    expect(lines.sublist(2), ['A1 ×5', 'H7 ×3']);
  });

  test('usage text groups thousands', () {
    final lines = usageText(title: '大图', boardSummary: summary, rows: usageRows({0: 12345}, palette)).split('\n');
    expect(lines[1], endsWith(' · 共 12,345 颗 · 1 种颜色'));
    expect(lines[2], 'A1 ×12,345');
  });
}
