import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/boards/board_layout.dart';
import '../../core/color/palette.dart';
import '../../core/grid/grid_codec.dart';
import '../../core/imaging/compose.dart';
import '../../core/imaging/params.dart';
import '../../data/app_flags.dart';
import '../../data/project_store.dart';
import '../common/thumbnail.dart';

const _dir = 'assets/samples';

/// Creates the bundled sample works (猫头鹰, 小猫) on first launch, once:
/// after that, or if the user deletes them, they never come back. Either all
/// are created and recorded, or — on any failure — none are kept and nothing
/// is recorded, so the next launch tries again.
Future<void> seedSamples({
  required ProjectStore store,
  required AssetBundle bundle,
  required Future<Palette> Function(String id) palette,
  required AppFlags flags,
}) async {
  if (await flags.read(kSamplesSeeded) != null) return;
  final created = <int>[];
  try {
    final list = jsonDecode(await bundle.loadString('$_dir/samples.json', cache: false)) as List;
    for (final e in list.cast<Map<String, dynamic>>()) {
      final source = await bundle.load('$_dir/${e['source']}');
      final gridBytes = await bundle.load('$_dir/${e['grid']}');
      final grid = decodeGrid(Uint8List.sublistView(gridBytes));
      final pegs = e['boardPegs'] as int;
      created.add(await store.create(
        name: e['name'] as String,
        setup: ProjectSetup(
          paletteId: e['paletteId'] as String,
          board: BoardType.values.firstWhere((b) => b.pegs == pegs),
          cols: e['cols'] as int,
          rows: e['rows'] as int,
          params: ProcessParams.forPreset(Preset.cartoon),
          composition: const Composition(),
        ),
        sourcePng: Uint8List.sublistView(source),
        grid: grid,
        thumbnailPng: await thumbnailPng(grid, await palette(grid.paletteId)),
      ));
    }
    await flags.write(kSampleProjectIds, created.join(','));
    await flags.write(kSamplesSeeded, '1');
  } catch (e) {
    debugPrint('sample works not created: $e');
    for (final id in created) {
      try {
        await store.delete(id);
      } catch (_) {}
    }
  }
}
