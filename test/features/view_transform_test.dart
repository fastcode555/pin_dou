import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/pattern/view_transform.dart';

void main() {
  test('fit centers the cells in the viewport', () {
    final v = ViewTransform.fit(const Size(10, 10), const Size(200, 100), padding: 0);
    expect(v.scale, 10);
    expect(v.offset, const Offset(50, 0));
  });

  test('fit leaves the padding around the cells', () {
    final v = ViewTransform.fit(const Size(10, 10), const Size(216, 116));
    expect(v.scale, 10);
    expect(v.offset, const Offset(58, 8));
  });

  test('toScene and toScreen are inverse', () {
    const v = ViewTransform(4, Offset(10, 20));
    expect(v.toScene(const Offset(18, 32)), const Offset(2, 3));
    expect(v.toScreen(const Offset(2, 3)), const Offset(18, 32));
    expect(v.panBy(const Offset(1, -1)).offset, const Offset(11, 19));
  });

  test('zoomAt keeps the focal point over the same cell', () {
    const v = ViewTransform(10, Offset(5, 7));
    const focal = Offset(123, 77);
    final before = v.toScene(focal);
    final z = v.zoomAt(focal, 2.5, minScale: 1, maxScale: 100);
    expect(z.scale, 25);
    final after = z.toScene(focal);
    expect(after.dx, closeTo(before.dx, 1e-9));
    expect(after.dy, closeTo(before.dy, 1e-9));
  });

  test('zoomAt stops at the scale limits', () {
    const v = ViewTransform(10, Offset.zero);
    expect(v.zoomAt(Offset.zero, 100, minScale: 5, maxScale: 48).scale, 48);
    expect(v.zoomAt(Offset.zero, 0.01, minScale: 5, maxScale: 48).scale, 5);
  });

  test('clampTo keeps part of the pattern on screen after a huge pan', () {
    const cells = Size(10, 10), viewport = Size(200, 100);
    final v = ViewTransform.fit(cells, viewport, padding: 0);
    final left = v.panBy(const Offset(-10000, -10000)).clampTo(cells, viewport);
    // 100 px of content: at least 48 px of it stays inside.
    expect(left.toScreen(const Offset(10, 10)).dx, greaterThanOrEqualTo(48));
    expect(left.toScreen(const Offset(10, 10)).dy, greaterThanOrEqualTo(48));
    final right = v.panBy(const Offset(10000, 10000)).clampTo(cells, viewport);
    expect(right.offset.dx, lessThanOrEqualTo(200 - 48));
    expect(right.offset.dy, lessThanOrEqualTo(100 - 48));
    // A pattern already on screen stays where it is.
    expect(v.clampTo(cells, viewport), v);
  });

  test('clampTo keeps a tiny pattern fully on screen', () {
    // 2 cells × 5 px = 10 px of content: all of it must stay inside.
    const v = ViewTransform(5, Offset(-500, 500));
    final c = v.clampTo(const Size(2, 2), const Size(200, 100));
    expect(c.offset, const Offset(0, 90));
  });
}
