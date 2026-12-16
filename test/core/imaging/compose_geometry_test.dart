import 'package:pin_dou/core/imaging/compose.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/images.dart';

void main() {
  test('cover centers and crops the long axis', () {
    final r = composeRect(200, 100, const Composition(), 52, 52); // 2:1 image covering a square
    expect(r.height, 52);
    expect(r.width, 104);
    expect(r.left, -26);
    expect(r.top, 0);
  });

  test('contain letterboxes, topLeft align pins to origin', () {
    final r = composeRect(200, 100, const Composition(fit: FitMode.contain), 52, 52);
    expect((r.width, r.height, r.left, r.top), (52, 26, 0, 13));
    final tl = composeRect(
        200, 100, const Composition(fit: FitMode.contain, align: GridAlign.topLeft), 52, 52);
    expect((tl.left, tl.top), (0, 0));
  });

  test('pan moves image with the finger and clamps', () {
    const c = Composition();
    final right = panComposition(c, srcW: 200, srcH: 100, outW: 52, outH: 52, dx: 13, dy: 0);
    expect(composeRect(200, 100, right, 52, 52).left, -13);
    expect(right.offsetY, 0); // no vertical room to move
    final far = panComposition(c, srcW: 200, srcH: 100, outW: 52, outH: 52, dx: 999, dy: 0);
    expect(far.offsetX, -1);
    expect(composeRect(200, 100, far, 52, 52).left, 0);
  });

  test('pan in contain mode changes nothing', () {
    const c = Composition(fit: FitMode.contain);
    final moved = panComposition(c, srcW: 200, srcH: 100, outW: 52, outH: 52, dx: 10, dy: 10);
    expect(moved, c);
  });

  test('zoom clamps to 1..8', () {
    expect(zoomComposition(const Composition(), 0.5).zoom, 1);
    expect(zoomComposition(const Composition(zoom: 6), 2).zoom, 8);
    expect(zoomComposition(const Composition(zoom: 2), 1.5).zoom, 3);
  });

  test('estimateBeadCount: cover fills all, contain counts covered cells', () {
    final img = solidImage(200, 100, 0xFF336699);
    expect(estimateBeadCount(img, const Composition(), 52, 52), 52 * 52);
    expect(estimateBeadCount(img, const Composition(fit: FitMode.contain), 52, 52), 52 * 26);
  });

  test('estimateBeadCount leaves out cells on transparent pixels', () {
    expect(estimateBeadCount(leftClearImage(100, 100, 0xFF336699), const Composition(), 10, 10), 50);
  });
}
