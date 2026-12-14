import 'dart:math';

import '../color/lab.dart';

/// k-means in Lab (ΔE76² distance) with k-means++ seeding from `Random(seed)`.
/// Returns distinct input points directly when there are at most [k] of them.
List<Lab> kmeansLab(List<Lab> points, int k,
    {int seed = 42, int maxIterations = 20}) {
  if (points.isEmpty || k <= 0) return [];
  final distinct = <Lab>{};
  for (final p in points) {
    distinct.add(p);
    if (distinct.length > k) break;
  }
  if (distinct.length <= k) return distinct.toList();

  final rnd = Random(seed);
  final n = points.length;
  final centers = <Lab>[points[rnd.nextInt(n)]];
  final minD = List<double>.generate(n, (i) => deltaE76Sq(points[i], centers[0]));
  while (centers.length < k) {
    final sum = minD.fold<double>(0, (a, b) => a + b);
    var target = rnd.nextDouble() * sum;
    var chosen = n - 1;
    for (var i = 0; i < n; i++) {
      target -= minD[i];
      if (target <= 0 && minD[i] > 0) {
        chosen = i;
        break;
      }
    }
    final c = points[chosen];
    centers.add(c);
    for (var i = 0; i < n; i++) {
      final d = deltaE76Sq(points[i], c);
      if (d < minD[i]) minD[i] = d;
    }
  }

  final assign = List<int>.filled(n, -1);
  for (var iter = 0; iter < maxIterations; iter++) {
    var changed = false;
    for (var i = 0; i < n; i++) {
      var best = 0;
      var bestD = double.infinity;
      for (var c = 0; c < k; c++) {
        final d = deltaE76Sq(points[i], centers[c]);
        if (d < bestD) {
          bestD = d;
          best = c;
        }
      }
      if (assign[i] != best) {
        assign[i] = best;
        changed = true;
      }
    }
    if (!changed) break;
    final sl = List<double>.filled(k, 0);
    final sa = List<double>.filled(k, 0);
    final sb = List<double>.filled(k, 0);
    final cnt = List<int>.filled(k, 0);
    for (var i = 0; i < n; i++) {
      final c = assign[i];
      sl[c] += points[i].l;
      sa[c] += points[i].a;
      sb[c] += points[i].b;
      cnt[c]++;
    }
    for (var c = 0; c < k; c++) {
      if (cnt[c] > 0) centers[c] = Lab(sl[c] / cnt[c], sa[c] / cnt[c], sb[c] / cnt[c]);
    }
  }
  return centers;
}
