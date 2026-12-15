import 'dart:math' as math;

import 'board_layout.dart';

const double defaultPitchMm = 2.6;
const double defaultShrinkPct = 2.5;

/// Finished size in cm of [cells] beads after ironing shrinkage.
double finishedSizeCm(int cells,
        {double pitchMm = defaultPitchMm, double shrinkPct = defaultShrinkPct}) =>
    cells * pitchMm * (1 - shrinkPct / 100) / 10;

/// Board counts whose finished width reaches [widthCm]; rows follow
/// [imageAspect] (width / height). Not clamped to [BoardType.maxPerSide].
({int cols, int rows}) blocksForWidth({
  required double widthCm,
  required BoardType type,
  required double imageAspect,
  double pitchMm = defaultPitchMm,
  double shrinkPct = defaultShrinkPct,
}) {
  if (!(widthCm > 0) || !widthCm.isFinite || !(imageAspect > 0) || !imageAspect.isFinite) {
    throw ArgumentError('widthCm and imageAspect must be positive');
  }
  final boardMm = type.pegs * pitchMm * (1 - shrinkPct / 100);
  // Ratios are capped before ceil(): a huge width overflows to infinity.
  final cols = math.min(widthCm * 10 / boardMm, 1e9).ceil().clamp(1, 1 << 30);
  final rows = math.min(cols / imageAspect, 1e9).ceil().clamp(1, 1 << 30);
  return (cols: cols, rows: rows);
}

/// Smallest board grid whose finished width reaches [widthCm]; rows follow
/// [imageAspect] (width / height). Throws [ArgumentError] past the board limit.
BoardLayout layoutForWidth({
  required double widthCm,
  required BoardType type,
  required double imageAspect,
  double pitchMm = defaultPitchMm,
  double shrinkPct = defaultShrinkPct,
}) {
  final b = blocksForWidth(
      widthCm: widthCm, type: type, imageAspect: imageAspect, pitchMm: pitchMm, shrinkPct: shrinkPct);
  return BoardLayout(type, cols: b.cols, rows: b.rows);
}
