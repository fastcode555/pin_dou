import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/color_set.dart';
import 'package:pin_dou/core/color/palette.dart';

void main() {
  final mard = Palette.fromJson(jsonDecode(File('assets/palettes/mard-221.json').readAsStringSync()));

  test('bead codes are read from spaces, commas and new lines, upper-cased, once each', () {
    expect(parseBeadCodes(' h4, H7\nd7  b5，C2;H4 '), ['H4', 'H7', 'D7', 'B5', 'C2']);
    expect(parseBeadCodes('  '), isEmpty);
  });

  test('a color set picks its colors out of the palette, in palette order, skipping unknown codes', () {
    const set = ColorSet(id: 1, name: '小盒', paletteId: 'mard-221', codes: ['B5', 'A1', 'ZZ9']);
    expect(set.indicesIn(mard), [mard.indexOfCode('A1'), mard.indexOfCode('B5')]);
  });

  test('color sets survive a JSON round trip; unreadable JSON gives none', () {
    const sets = [
      ColorSet(id: 1, name: '我的 48 色', paletteId: 'mard-221', codes: ['H4', 'A4']),
      ColorSet(id: 3, name: '小盒', paletteId: 'mard-291', codes: []),
    ];
    expect(colorSetsFromJson(colorSetsToJson(sets)), sets);
    expect(colorSetsFromJson('not json'), isEmpty);
    expect(colorSetsFromJson('[{"id":"x"}]'), isEmpty);
    expect(colorSetsFromJson(null), isEmpty);
  });

  test('the default 48 are 48 distinct MARD 221 codes', () {
    expect(myFortyEightCodes.length, 48);
    expect(myFortyEightCodes.toSet().length, 48);
    for (final c in myFortyEightCodes) {
      expect(mard.indexOfCode(c), isNonNegative, reason: c);
    }
  });
}
