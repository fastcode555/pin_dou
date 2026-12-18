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

  test('zoom clamps to 0.2..8', () {
    expect(zoomComposition(const Composition(), 0.5).zoom, 0.5);
    expect(zoomComposition(const Composition(zoom: 0.3), 0.5).zoom, 0.2);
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

  test('zoom below 1 shrinks the picture inside the board, placed by align', () {
    final r = composeRect(100, 100, const Composition(fit: FitMode.contain, zoom: 0.5), 104, 104);
    expect((r.width, r.height, r.left, r.top), (52, 52, 26, 26));
    final tl = composeRect(100, 100, const Composition(fit: FitMode.contain, zoom: 0.5, align: GridAlign.topLeft), 104, 104);
    expect((tl.left, tl.top), (0, 0));
    // Cover at 50%: a 2:1 picture covering 52 rows is 104 wide, so it now spans 52x26, centred.
    final c = composeRect(200, 100, const Composition(zoom: 0.5), 52, 52);
    expect((c.width, c.height, c.left, c.top), (52, 26, 0, 13));
  });

  test('a shrunk picture cannot be dragged', () {
    const c = Composition(fit: FitMode.contain, zoom: 0.5);
    expect(panComposition(c, srcW: 100, srcH: 100, outW: 104, outH: 104, dx: 10, dy: 10), c);
  });

  test('estimateBeadCount drops with the zoom', () {
    final img = solidImage(100, 100, 0xFF336699);
    expect(estimateBeadCount(img, const Composition(fit: FitMode.contain, zoom: 0.5), 104, 104), 52 * 52);
  });

  test('patternCells is the part of the board the picture covers', () {
    expect(patternCells(200, 100, const Composition(fit: FitMode.contain), 52, 52), (52, 26));
    expect(patternCells(100, 100, const Composition(fit: FitMode.contain, zoom: 0.85), 104, 104), (88, 88));
    expect(patternCells(200, 100, const Composition(), 52, 52), (52, 52)); // cover: cropped to the board
    expect(patternCells(0, 0, const Composition(), 52, 52), (0, 0));
  });
}
