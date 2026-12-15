import 'dart:typed_data';

import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/progress.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/data/project_store.dart';

import 'app_harness.dart';

/// A real 2×2 PNG (red, green / blue, white), so pages can decode the source.
final Uint8List realPng = Uint8List.fromList([
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 2, 0, 0, 0, 2, 8, 2, 0, 0, 0, //
  253, 212, 154, 115, 0, 0, 0, 18, 73, 68, 65, 84, 120, 218, 99, 248, 207, 192, 192, 0, 194, 12, 255, //
  129, 0, 0, 31, 238, 5, 251, 241, 171, 186, 119, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

/// Saves a project straight into [env]'s storage. The grid defaults to every
/// cell holding the palette's first color. Real file I/O: in widget tests call
/// it inside `runAsync`.
Future<int> seedProject(
  TestEnv env, {
  String name = '测试作品',
  String paletteId = 'mard-221',
  BoardType board = BoardType.pegs52,
  int cols = 1,
  int rows = 1,
  BeadGrid? grid,
  BoardProgress? progress,
  ProcessParams? params,
  bool sourceIsPng = true,
}) async {
  final store = ProjectStore(env.db, env.root);
  final w = board.pegs * cols, h = board.pegs * rows;
  final id = await store.create(
    name: name,
    setup: ProjectSetup(
      paletteId: paletteId,
      board: board,
      cols: cols,
      rows: rows,
      params: params ?? ProcessParams.forPreset(Preset.cartoon),
      composition: const Composition(),
    ),
    sourcePng: sourceIsPng ? realPng : Uint8List.fromList([1, 2, 3]),
    grid: grid ?? (BeadGrid(w, h, paletteId)..cells.fillRange(0, w * h, 1)),
    thumbnailPng: realPng,
  );
  if (progress != null) await store.saveProgress(id, progress);
  return id;
}
