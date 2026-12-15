import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../../core/grid/grid_raster.dart';
import 'image_codec.dart';

/// PNG of [grid] for the project list, about 320 px on its long side.
Future<Uint8List> thumbnailPng(BeadGrid grid, Palette palette) {
  final cellPx = math.max(1, 320 ~/ math.max(grid.width, grid.height));
  return encodePng(gridToRaster(grid, palette, cellPx: cellPx));
}
