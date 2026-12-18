import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/core/imaging/params_json.dart';

void main() {
  test('params round trip for every preset (through a JSON string)', () {
    for (final p in Preset.values) {
      final x = ProcessParams.forPreset(p)
          .copyWith(colorCount: 33, dither: true, outlineColorIndex: 7, majority: true, comic: true, comicStrength: 80);
      final decoded = jsonDecode(jsonEncode(paramsToJson(x))) as Map<String, Object?>;
      expect(paramsFromJson(decoded), x);
    }
  });

  test('null outlineColorIndex round trips', () {
    final x = ProcessParams.forPreset(Preset.cartoon);
    expect(paramsFromJson(paramsToJson(x)).outlineColorIndex, isNull);
  });

  test('missing fields fall back to preset defaults', () {
    expect(paramsFromJson({'preset': 'pet'}), ProcessParams.forPreset(Preset.pet));
  });

  test('older data without the comic and majority fields gets them off, strength 50', () {
    final p = paramsFromJson({'preset': 'cartoon', 'colorCount': 12});
    expect(p.majority, isFalse);
    expect(p.comic, isFalse);
    expect(p.comicStrength, 50);
  });

  test('unknown enum throws', () {
    expect(() => paramsFromJson({'preset': 'nope'}), throwsFormatException);
    expect(() => paramsFromJson({'preset': 'pet', 'smoothing': 'x'}),
        throwsFormatException);
  });

  test('composition round trip', () {
    const c = Composition(
        fit: FitMode.contain,
        zoom: 2.5,
        offsetX: -0.3,
        offsetY: 1,
        align: GridAlign.topLeft);
    final decoded = jsonDecode(jsonEncode(compositionToJson(c))) as Map<String, Object?>;
    expect(compositionFromJson(decoded), c);
  });

  test('composition defaults for missing fields', () {
    expect(compositionFromJson(const {}), const Composition());
  });
}
