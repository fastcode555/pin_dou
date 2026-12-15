import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/usage.dart';
import 'package:pin_dou/core/color/palette.dart';

void main() {
  final palette = Palette('t', 'T', 2.6, [
    PaletteColor('A1', 'a', 0xFF000001),
    PaletteColor('A2', 'b', 0xFF000002),
    PaletteColor('A3', 'c', 0xFF000003),
  ]);

  test('usage rows sort by count and compare with stock', () {
    final rows = usageRows({0: 10, 1: 30, 2: 5}, palette, stock: {
      'A1': (owned: true, count: 8),
      'A2': (owned: false, count: 99),
      'A3': (owned: true, count: null),
    });
    expect(rows.map((r) => r.index), [1, 0, 2]);
    expect(rows.map((r) => r.color.code), ['A2', 'A1', 'A3']);
    expect(rows.map((r) => r.count), [30, 10, 5]);
    expect(rows.map((r) => r.stock), [Stock.missing, Stock.short, Stock.owned]);
    expect(rows.map((r) => r.shortBy), [30, 2, 0]);
  });

  test('enough, unlisted and unknown stock', () {
    final rows = usageRows({0: 10, 1: 4}, palette, stock: {'A1': (owned: true, count: 10)});
    expect(rows.map((r) => r.stock), [Stock.enough, Stock.missing]);
    expect(rows.map((r) => r.shortBy), [0, 4]);
    expect(usageRows({0: 10}, palette).single.stock, Stock.unknown);
  });

  test('equal counts keep palette order and zero counts are left out', () {
    final rows = usageRows({2: 5, 0: 5, 1: 0}, palette);
    expect(rows.map((r) => r.index), [0, 2]);
  });
}
