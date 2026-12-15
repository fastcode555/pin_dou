import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/sizing.dart';

void main() {
  test('defaults', () {
    expect(defaultPitchMm, 2.6);
    expect(defaultShrinkPct, 2.5);
  });

  test('finishedSizeCm', () {
    expect(finishedSizeCm(104), closeTo(26.36, 0.01));
    expect(finishedSizeCm(52, shrinkPct: 0), closeTo(13.52, 1e-9));
  });

  test('layoutForWidth', () {
    final a = layoutForWidth(widthCm: 20, type: BoardType.pegs52, imageAspect: 1);
    expect((a.cols, a.rows), (2, 2));
    final b = layoutForWidth(widthCm: 20, type: BoardType.pegs52, imageAspect: 2);
    expect((b.cols, b.rows), (2, 1));
    final c = layoutForWidth(widthCm: 10, type: BoardType.pegs104, imageAspect: 1);
    expect((c.cols, c.rows), (1, 1));
    expect(c.type, BoardType.pegs104);
  });

  test('layoutForWidth extreme aspect', () {
    final wide = layoutForWidth(widthCm: 20, type: BoardType.pegs52, imageAspect: 10);
    expect(wide.rows, 1);
    expect(
        () => layoutForWidth(widthCm: 20, type: BoardType.pegs52, imageAspect: 0.1),
        throwsArgumentError);
    expect(
        () => layoutForWidth(widthCm: 200, type: BoardType.pegs52, imageAspect: 1),
        throwsArgumentError);
  });

  test('blocksForWidth returns unclamped counts', () {
    final b = blocksForWidth(widthCm: 500, type: BoardType.pegs52, imageAspect: 4 / 3);
    expect((b.cols, b.rows), (38, 29));
    final small = blocksForWidth(widthCm: 30, type: BoardType.pegs52, imageAspect: 4 / 3);
    expect((small.cols, small.rows), (3, 3));
  });

  test('blocksForWidth rejects non-positive and NaN', () {
    for (final w in [0.0, -1.0, double.nan, double.infinity]) {
      expect(() => blocksForWidth(widthCm: w, type: BoardType.pegs52, imageAspect: 1),
          throwsArgumentError, reason: '$w');
    }
  });

  test('blocksForWidth clamps widths that overflow to infinity', () {
    final b = blocksForWidth(widthCm: 1e308, type: BoardType.pegs52, imageAspect: 1);
    expect(b.cols, greaterThan(6));
    expect(b.rows, greaterThan(6));
  });
}
