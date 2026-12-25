import 'dart:math' as math;

import '../color/palette.dart';
import '../grid/bead_grid.dart';
import 'adjust.dart';
import 'bilateral.dart';
import 'cells.dart';
import 'cleanup.dart';
import 'compose.dart';
import 'lines.dart';
import 'outline.dart';
import 'params.dart';
import 'quantize.dart';
import 'raster.dart';

const int maxGridSide = 312;
const int _maxWorkSide = 1248;

/// Work-image pixels per grid cell: 4, reduced so the long side ≤ 1248px.
int workScaleFor(int gridW, int gridH) =>
    math.max(1, math.min(4, _maxWorkSide ~/ math.max(gridW, gridH)));

class PipelineInput {
  final RgbaImage source;
  final Composition composition;
  final int gridWidth;
  final int gridHeight;
  final Palette palette;
  final ProcessParams params;

  /// Palette indices the pattern may use (a color set, the colors the user owns, or both); all of the
  /// palette when null. Required when `params.onlyOwned`.
  final List<int>? allowedIndices;

  const PipelineInput({
    required this.source,
    required this.composition,
    required this.gridWidth,
    required this.gridHeight,
    required this.palette,
    required this.params,
    this.allowedIndices,
  });
}

class _PreKey {
  final RgbaImage source;
  final Composition composition;
  final int w, h;
  final Smoothing smoothing;
  final int contrast, saturation, brightness;
  final bool majority, comic;
  final int comicStrength;

  _PreKey(PipelineInput i)
      : source = i.source,
        composition = i.composition,
        w = i.gridWidth,
        h = i.gridHeight,
        smoothing = i.params.smoothing,
        contrast = i.params.contrast,
        saturation = i.params.saturation,
        brightness = i.params.brightness,
        majority = i.params.majority,
        comic = i.params.comic,
        comicStrength = i.params.comicStrength;

  bool matches(_PreKey o) =>
      identical(source, o.source) &&
      composition == o.composition &&
      w == o.w &&
      h == o.h &&
      smoothing == o.smoothing &&
      contrast == o.contrast &&
      saturation == o.saturation &&
      brightness == o.brightness &&
      majority == o.majority &&
      comic == o.comic &&
      comicStrength == o.comicStrength;
}

/// Image → bead pattern (design §7.1). Caches the most recent preprocessing
/// (compose → adjust → smooth → sample) so palette-side tweaks are cheap.
class Pipeline {
  _PreKey? _key;
  CellSamples? _cells;
  int _preprocessRuns = 0;

  int get preprocessRuns => _preprocessRuns;

  BeadGrid run(PipelineInput input) {
    final w = input.gridWidth, h = input.gridHeight;
    if (w < 1 || w > maxGridSide || h < 1 || h > maxGridSide) {
      throw ArgumentError('grid ${w}x$h out of range 1..$maxGridSide');
    }
    final params = input.params;
    final allowed = input.allowedIndices;
    if (allowed != null && allowed.isEmpty) throw ArgumentError('没有可用的颜色');
    if (params.onlyOwned && allowed == null) throw ArgumentError('库存里没有该色卡的颜色');

    final key = _PreKey(input);
    var cells = _cells;
    if (cells == null || !_key!.matches(key)) {
      // When each source pixel covers at least one cell (small images, pixel
      // art), sample cells directly by nearest neighbour: supersampling would
      // average across source-pixel edges and invent in-between colors.
      final src = input.source;
      final upscaling = src.width > 0 &&
          src.height > 0 &&
          composeScale(src, input.composition, w, h) >= 1;
      final k = upscaling ? 1 : workScaleFor(w, h);
      var work = composeToWork(input.source, input.composition, w * k, h * k);
      work = adjustColors(work,
          contrast: params.contrast,
          saturation: params.saturation,
          brightness: params.brightness);
      work = bilateralFilter(work, params.smoothing);
      final lines = params.comic ? darkLineMask(work, radius: k, strength: params.comicStrength) : null;
      cells = sampleCells(work, w, h,
          majority: params.majority, lineMask: lines, lineCoverage: lineCoverage(params.comicStrength));
      _cells = cells;
      _key = key;
      _preprocessRuns++;
    }

    var grid = quantize(cells, input.palette,
        colorCount: params.colorCount, allowed: allowed, dither: params.dither);
    // Dithering scatters single beads on purpose; cleaning them would undo it.
    final quantized = grid;
    if (!params.dither) grid = removeOrphans(grid, params.orphanThreshold, palette: input.palette);
    if (cells.lines != null) {
      grid = inkLines(grid, quantized, cells, input.palette,
          inkLightness: inkLightness(params.comicStrength), colorIndex: params.outlineColorIndex);
    }
    if (params.outline) {
      grid = addOutline(grid, input.palette, colorIndex: params.outlineColorIndex);
    }
    return grid;
  }
}
