import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/raster.dart';
import 'package:pin_dou/platform/subject_segmenter.dart';

const _n = 320;

/// A green-to-blue gradient with light noise and, in the middle, a red disc with a highlight.
RgbaImage scene() {
  final noise = math.Random(7);
  final px = Uint8List(_n * _n * 4);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final i = (y * _n + x) * 4;
      final d = math.sqrt(math.pow(x - _n / 2, 2) + math.pow(y - _n / 2, 2));
      final (r, g, b) = d < _n * 0.28
          ? _disc(math.max(0.0, 1 - math.sqrt(math.pow(x - _n * 0.42, 2) + math.pow(y - _n * 0.42, 2)) / (_n * 0.12)))
          : (60 + noise.nextInt(12), 150 - 50 * y ~/ _n + noise.nextInt(12), 120 + 100 * y ~/ _n + noise.nextInt(12));
      px[i] = r.clamp(0, 255);
      px[i + 1] = g.clamp(0, 255);
      px[i + 2] = b.clamp(0, 255);
      px[i + 3] = 255;
    }
  }
  return RgbaImage(_n, _n, px);
}

(int, int, int) _disc(double highlight) =>
    ((200 + 55 * highlight).round(), (30 + 150 * highlight).round(), (40 + 150 * highlight).round());

/// Runs on a real device as the app's entry point and prints the result to the device log, e.g.
/// `flutter run -t integration_test/segmenter_test.dart` or, on Android,
/// `./gradlew assembleDebug -Ptarget=integration_test/segmenter_test.dart` + `adb install` (log tag `flutter`).
/// It uses flutter_test's live binding: see the note on `integration_test` in pubspec.yaml.
void main() {
  LiveTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the device finds the subject in the middle', (t) async {
    final segmenter = ChannelSubjectSegmenter();
    expect(await segmenter.available(), isTrue);
    final img = scene();
    for (final run in ['first', 'second']) {
      final watch = Stopwatch()..start();
      final mask = (await segmenter.foregroundMask(img))!;
      debugPrint('segmenter $run run: ${watch.elapsedMilliseconds} ms');
      expect(mask.length, _n * _n);
      int at(int x, int y) => mask[y * _n + x];
      expect(at(_n ~/ 2, _n ~/ 2), greaterThanOrEqualTo(200), reason: 'disc centre');
      for (final (x, y) in [(2, 2), (_n - 3, 2), (2, _n - 3), (_n - 3, _n - 3)]) {
        expect(at(x, y), lessThanOrEqualTo(60), reason: 'corner ($x, $y)');
      }
    }
  });
}
