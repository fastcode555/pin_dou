import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';

final testJson = <String, dynamic>{
  'id': 't',
  'name': 'T',
  'beadSize': 2.6,
  'colors': [
    {'code': 'A1', 'name': 'A1', 'hex': '#FF0000'},
    {'code': 'B1', 'name': 'B1', 'hex': '#00ff00'},
    {'code': 'C1', 'name': 'C1', 'hex': '0000FF'},
  ],
};

void main() {
  test('parseHex', () {
    expect(parseHex('#FAF5CD'), 0xFFFAF5CD);
    expect(parseHex('faf5cd'), 0xFFFAF5CD);
    expect(() => parseHex('#FFF'), throwsFormatException);
    expect(() => parseHex('#FAF5CD80'), throwsFormatException);
    expect(() => parseHex('#GGGGGG'), throwsFormatException);
  });

  test('fromJson keeps order and computes lab', () {
    final p = Palette.fromJson(testJson);
    expect(p.id, 't');
    expect(p.name, 'T');
    expect(p.beadSize, 2.6);
    expect(p.colors.length, 3);
    expect(p.colors[1].code, 'B1');
    expect(p.colors[0].r, 255);
    expect(p.colors[0].g, 0);
    expect(p.colors[2].b, 255);
    expect(p.colors[0].lab.l, closeTo(53.24, 0.05));
  });

  test('indexOfCode', () {
    final p = Palette.fromJson(testJson);
    expect(p.indexOfCode('C1'), 2);
    expect(p.indexOfCode('ZZ'), -1);
  });

  test('withOverrides replaces hex and lab', () {
    final p = Palette.fromJson(testJson).withOverrides({'A1': '#000000', 'ZZ': '#FFFFFF'});
    expect(p.colors.length, 3);
    expect(p.colors[0].argb, 0xFF000000);
    expect(p.colors[0].lab.l, closeTo(0, 1e-6));
    expect(p.colors[1].argb, 0xFF00FF00);
  });

  test('indicesOf', () {
    final p = Palette.fromJson(testJson);
    expect(p.indicesOf({'C1', 'A1'}), [0, 2]);
    expect(() => p.indicesOf({'X'}), throwsArgumentError);
  });
}
