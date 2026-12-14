import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/lab.dart';
import 'package:pin_dou/core/color/matcher.dart';
import 'package:pin_dou/core/color/palette.dart';

import 'palette_test.dart' show testJson;

void main() {
  final p = Palette.fromJson(testJson);

  test('nearestIndex picks closest by deltaE2000', () {
    expect(nearestIndex(rgbToLab(250, 10, 10), p), 0);
    expect(nearestIndex(rgbToLab(10, 10, 240), p), 2);
  });

  test('nearestIndex respects allowed', () {
    final idx = nearestIndex(rgbToLab(250, 10, 10), p, allowed: [1, 2]);
    expect(idx, isNot(0));
    expect([1, 2], contains(idx));
  });

  test('nearestIndex single allowed color', () {
    expect(nearestIndex(rgbToLab(250, 10, 10), p, allowed: [2]), 2);
  });

  test('nearestIndex tie picks lower index', () {
    final dup = Palette.fromJson({
      ...testJson,
      'colors': [
        {'code': 'X', 'name': 'X', 'hex': '#123456'},
        {'code': 'Y', 'name': 'Y', 'hex': '#123456'},
      ],
    });
    expect(nearestIndex(rgbToLab(0x12, 0x34, 0x56), dup), 0);
  });

  test('nearestIndex empty allowed throws', () {
    expect(() => nearestIndex(rgbToLab(0, 0, 0), p, allowed: []), throwsArgumentError);
  });
}
