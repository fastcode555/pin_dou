import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/core/imaging/params_json.dart';

void main() {
  test('params round trip for every preset (through a JSON string)', () {
    for (final p in Preset.values) {
      final x = ProcessParams.forPreset(p)
          .copyWith(colorCount: 33, dither: true, outlineColorIndex: 7);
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
