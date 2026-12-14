import 'lab.dart';
import 'palette.dart';

/// Index into [p].colors of the color closest to [c] by ΔE2000.
/// When [allowed] is given, only those indices are considered.
/// Ties resolve to the lower index.
int nearestIndex(Lab c, Palette p, {List<int>? allowed}) {
  if (allowed != null && allowed.isEmpty) {
    throw ArgumentError.value(allowed, 'allowed', 'must not be empty');
  }
  final candidates = allowed ?? List<int>.generate(p.colors.length, (i) => i);
  var best = -1;
  var bestDist = double.infinity;
  for (final i in candidates) {
    final d = deltaE2000(c, p.colors[i].lab);
    if (d < bestDist || (d == bestDist && i < best)) {
      bestDist = d;
      best = i;
    }
  }
  return best;
}
