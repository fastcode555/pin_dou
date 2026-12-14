import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/bilateral.dart';
import 'package:pin_dou/core/imaging/params.dart';

void main() {
  test('presets match spec table', () {
    void check(Preset p, int colors, Smoothing s, int contrast, int sat,
        bool outline, int orphan) {
      final x = ProcessParams.forPreset(p);
      expect(x.preset, p);
      expect(x.colorCount, colors, reason: '$p colorCount');
      expect(x.smoothing, s, reason: '$p smoothing');
      expect(x.contrast, contrast, reason: '$p contrast');
      expect(x.saturation, sat, reason: '$p saturation');
      expect(x.brightness, 0);
      expect(x.dither, isFalse);
      expect(x.outline, outline, reason: '$p outline');
      expect(x.outlineColorIndex, isNull);
      expect(x.orphanThreshold, orphan, reason: '$p orphan');
      expect(x.onlyOwned, isFalse);
    }

    check(Preset.cartoon, 16, Smoothing.off, 0, 0, false, 1);
    check(Preset.portrait, 20, Smoothing.medium, 10, 15, true, 2);
    check(Preset.pet, 20, Smoothing.medium, 10, 10, true, 2);
    check(Preset.scenery, 28, Smoothing.weak, 5, 10, false, 2);
  });

  test('copyWith and equality', () {
    final a = ProcessParams.forPreset(Preset.portrait);
    final b = a.copyWith(colorCount: 8);
    expect(b.colorCount, 8);
    expect(b.smoothing, a.smoothing);
    expect(a == ProcessParams.forPreset(Preset.portrait), isTrue);
    expect(a == b, isFalse);
    expect(a.copyWith(outlineColorIndex: 3).outlineColorIndex, 3);
  });
}
