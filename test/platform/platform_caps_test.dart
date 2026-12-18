import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/platform/platform_caps.dart';

void main() {
  test('phones crop, shoot, share and save to the photo library', () {
    for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
      final c = PlatformCaps.of(p);
      expect((c.canShare, c.canCrop, c.hasCamera, c.saveTarget, c.isDesktop),
          (true, true, true, SaveTarget.gallery, false),
          reason: '$p');
    }
  });

  test('macOS shares but saves to files, without crop or camera', () {
    final c = PlatformCaps.of(TargetPlatform.macOS);
    expect((c.canShare, c.canCrop, c.hasCamera, c.saveTarget, c.isDesktop),
        (true, false, false, SaveTarget.files, true));
  });

  test('Windows and Linux only save to files', () {
    for (final p in [TargetPlatform.windows, TargetPlatform.linux]) {
      final c = PlatformCaps.of(p);
      expect((c.canShare, c.canCrop, c.hasCamera, c.saveTarget, c.isDesktop),
          (false, false, false, SaveTarget.files, true),
          reason: '$p');
    }
  });

  test('desktop keeps data in the app support folder, not the user\'s Documents', () {
    for (final p in TargetPlatform.values) {
      expect(PlatformCaps.of(p).dataInAppSupport, PlatformCaps.of(p).isDesktop, reason: '$p');
    }
    expect(PlatformCaps.of(TargetPlatform.windows).dataInAppSupport, isTrue);
    // Phones keep their existing data where it is.
    expect(PlatformCaps.of(TargetPlatform.android).dataInAppSupport, isFalse);
  });
}
