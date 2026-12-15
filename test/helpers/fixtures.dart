import 'dart:typed_data';

import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/data/project_store.dart';

ProjectSetup testSetup({BoardType board = BoardType.pegs52, int cols = 1, int rows = 1}) =>
    ProjectSetup(
      paletteId: 'mard-221',
      board: board,
      cols: cols,
      rows: rows,
      params: ProcessParams.forPreset(Preset.cartoon),
      composition: const Composition(),
    );

/// Arbitrary fixed bytes; the storage layer never decodes images.
Uint8List tinyPng() => Uint8List.fromList(List.generate(16, (i) => i));
