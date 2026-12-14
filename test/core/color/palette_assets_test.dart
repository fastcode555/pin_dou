import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';

Palette load(String path) =>
    Palette.fromJson(jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>);

void main() {
  test('mard-221 asset', () {
    final p = load('assets/palettes/mard-221.json');
    expect(p.id, 'mard-221');
    expect(p.name, 'MARD 221');
    expect(p.beadSize, 2.6);
    expect(p.colors.length, 221);
    expect(p.colors.first.code, 'A1');
    expect(p.colors.first.argb, 0xFFFAF5CD);
    expect(p.colors.map((c) => c.code).toSet().length, 221);
  });

  test('mard-291 asset', () {
    final p = load('assets/palettes/mard-291.json');
    final p221 = load('assets/palettes/mard-221.json');
    expect(p.id, 'mard-291');
    expect(p.name, 'MARD 291');
    expect(p.colors.length, 291);
    expect(p.colors.first.argb, 0xFFFAF5CD);
    expect(p.colors.last.code, 'Q5');
    final codes = p.colors.map((c) => c.code).toSet();
    expect(codes.length, 291);
    expect(codes.containsAll(p221.colors.map((c) => c.code)), isTrue);
  });
}
