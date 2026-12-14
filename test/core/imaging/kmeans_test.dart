import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/lab.dart';
import 'package:pin_dou/core/imaging/kmeans.dart';

void main() {
  List<Lab> twoClusters() {
    final rnd = Random(5);
    double n() => rnd.nextDouble() * 4 - 2;
    return [
      for (var i = 0; i < 50; i++) Lab(30 + n(), n(), n()),
      for (var i = 0; i < 50; i++) Lab(80 + n(), 20 + n(), 20 + n()),
    ];
  }

  test('kmeans finds two clusters', () {
    final centers = kmeansLab(twoClusters(), 2);
    expect(centers.length, 2);
    for (final truth in const [Lab(30, 0, 0), Lab(80, 20, 20)]) {
      expect(centers.any((c) => deltaE76Sq(c, truth) < 4), isTrue,
          reason: '$truth not found in $centers');
    }
  });

  test('kmeans deterministic', () {
    expect(kmeansLab(twoClusters(), 3), kmeansLab(twoClusters(), 3));
  });

  test('kmeans with fewer distinct points than k', () {
    const pts = [Lab(1, 0, 0), Lab(2, 0, 0), Lab(1, 0, 0), Lab(3, 0, 0)];
    expect(kmeansLab(pts, 8), const [Lab(1, 0, 0), Lab(2, 0, 0), Lab(3, 0, 0)]);
  });

  test('kmeans empty input', () {
    expect(kmeansLab(const [], 4), isEmpty);
  });
}
