import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import 'candy/bead_art.dart';

/// PNG of [grid] as beads on white for the project list, about 320 px on its
/// long side: at least 4 px per cell, but never past 640 px (tiny cells are
/// drawn as squares).
Future<Uint8List> thumbnailPng(BeadGrid grid, Palette palette) async {
  final side = math.max(grid.width, grid.height);
  final cellPx = math.max(1, math.min(math.max(4, 320 ~/ side), 640 ~/ side));
  final image = await renderBeadImage(grid, palette, cellPx: cellPx);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
