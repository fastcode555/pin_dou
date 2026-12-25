import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/color_set.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/data/inventory_repository.dart';
import 'package:pin_dou/features/generate/allowed_colors.dart';

void main() {
  final mard = Palette.fromJson(jsonDecode(File('assets/palettes/mard-221.json').readAsStringSync()));
  int i(String code) => mard.indexOfCode(code);
  Map<String, InventoryEntry> own(List<String> codes) => {for (final c in codes) c: InventoryEntry(c, true, null)};
  const box = ColorSet(id: 1, name: '小盒', paletteId: 'mard-221', codes: ['A1', 'B5', 'H7']);

  test('no color set and not only-owned: the whole palette', () {
    final a = allowedColors(mard, set: null, inventory: null, onlyOwned: false);
    expect(a.indices, isNull);
    expect(a.problem, isNull);
  });

  test('a color set alone gives its colors', () {
    expect(allowedColors(mard, set: box, inventory: null, onlyOwned: false).indices, [i('A1'), i('B5'), i('H7')]);
  });

  test('only-owned alone gives the owned colors, or says to tick some first', () {
    expect(allowedColors(mard, set: null, inventory: own(['H7', 'A1']), onlyOwned: true).indices, [i('A1'), i('H7')]);
    final none = allowedColors(mard, set: null, inventory: own([]), onlyOwned: true);
    expect(none.indices, isEmpty);
    expect(none.problem, nothingOwnedHint);
  });

  test('a color set with only-owned gives the colors in both, or says none of the set is owned', () {
    expect(allowedColors(mard, set: box, inventory: own(['B5', 'C2']), onlyOwned: true).indices, [i('B5')]);
    final none = allowedColors(mard, set: box, inventory: own(['C2']), onlyOwned: true);
    expect(none.indices, isEmpty);
    expect(none.problem, '这个色库里的颜色，库存里还一种都没勾选');
  });

  test('an empty color set says to add colors', () {
    const empty = ColorSet(id: 2, name: '空', paletteId: 'mard-221', codes: ['ZZ1']);
    final a = allowedColors(mard, set: empty, inventory: null, onlyOwned: false);
    expect(a.indices, isEmpty);
    expect(a.problem, '这个色库里还没有颜色，先去「我的豆子」添加');
  });
}
