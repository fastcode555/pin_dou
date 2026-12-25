import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/boards/board_layout.dart';
import '../../core/color/color_set.dart';
import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../../core/imaging/compose.dart';
import '../../core/imaging/params.dart';
import '../../core/imaging/raster.dart';
import '../../data/app_flags.dart';
import '../../data/project_store.dart';
import '../common/format.dart';
import '../common/image_codec.dart';
import '../common/thumbnail.dart';

/// An unsaved (or being re-tuned) project, kept in memory only.
class Draft {
  /// Saved project being re-tuned; null for a new one.
  final int? projectId;
  final String? name;
  final RgbaImage source;
  final Uint8List sourcePng;
  final String paletteId;
  final BoardType board;
  final int cols;
  final int rows;
  final Composition composition;
  final ProcessParams params;

  /// The color set (of [paletteId]) the pattern is limited to; null for the whole palette.
  final int? colorSetId;

  /// Changed since it was started, opened or last saved.
  final bool dirty;

  const Draft({
    this.projectId,
    this.name,
    required this.source,
    required this.sourcePng,
    required this.paletteId,
    required this.board,
    required this.cols,
    required this.rows,
    required this.composition,
    required this.params,
    this.colorSetId,
    required this.dirty,
  });

  BoardLayout get layout => BoardLayout(board, cols: cols, rows: rows);

  ProjectSetup get setup => ProjectSetup(
        paletteId: paletteId,
        board: board,
        cols: cols,
        rows: rows,
        params: params,
        composition: composition,
        colorSetId: colorSetId,
      );

  Draft copyWith({
    int? projectId,
    String? name,
    RgbaImage? source,
    Uint8List? sourcePng,
    String? paletteId,
    BoardType? board,
    int? cols,
    int? rows,
    Composition? composition,
    ProcessParams? params,
    Object? colorSetId = _keep,
    bool? dirty,
  }) =>
      Draft(
        projectId: projectId ?? this.projectId,
        name: name ?? this.name,
        source: source ?? this.source,
        sourcePng: sourcePng ?? this.sourcePng,
        paletteId: paletteId ?? this.paletteId,
        board: board ?? this.board,
        cols: cols ?? this.cols,
        rows: rows ?? this.rows,
        composition: composition ?? this.composition,
        params: params ?? this.params,
        colorSetId: identical(colorSetId, _keep) ? this.colorSetId : colorSetId as int?,
        dirty: dirty ?? this.dirty,
      );
}

/// [Draft.copyWith]'s "leave as it is", so that null can clear the color set.
const _keep = Object();

class DraftNotifier extends Notifier<Draft?> {
  @override
  Draft? build() => null;

  /// New draft from an imported image; board and palette come from settings, unless a color set was used
  /// last ([kLastColorSetId]) and still exists: then that set and its palette.
  Future<void> start({required RgbaImage source, required Uint8List sourcePng}) async {
    final settings = await ref.read(settingsProvider.future);
    final lastId = int.tryParse(await ref.read(appFlagsProvider).read(kLastColorSetId) ?? '');
    final sets = lastId == null ? const <ColorSet>[] : await ref.read(colorSetRepositoryProvider).all();
    final last = sets.where((s) => s.id == lastId).firstOrNull;
    final aspect = source.width / source.height;
    final (cols, rows) = aspect >= 1.5 ? (2, 1) : (aspect <= 1 / 1.5 ? (1, 2) : (1, 1));
    final board = settings.defaultBoard;
    state = Draft(
      source: source,
      sourcePng: sourcePng,
      paletteId: last?.paletteId ?? settings.defaultPaletteId,
      colorSetId: last?.id,
      board: board,
      cols: math.min(cols, board.maxPerSide),
      rows: math.min(rows, board.maxPerSide),
      composition: const Composition(),
      params: ProcessParams.forPreset(Preset.portrait),
      dirty: true,
    );
  }

  /// Loads a saved project for re-tuning.
  Future<void> open(int projectId) async {
    final loaded = await ref.read(projectStoreProvider).loadForEditing(projectId);
    final s = loaded.setup;
    // A row with out-of-range board counts throws ArgumentError here.
    BoardLayout(s.board, cols: s.cols, rows: s.rows);
    final source = await decodeForProcessing(loaded.sourcePng);
    state = Draft(
      projectId: projectId,
      name: loaded.name,
      source: source,
      sourcePng: loaded.sourcePng,
      paletteId: s.paletteId,
      board: s.board,
      cols: s.cols,
      rows: s.rows,
      composition: s.composition,
      params: s.params,
      colorSetId: s.colorSetId,
      dirty: false,
    );
  }

  void _edit(Draft Function(Draft d) change) {
    final d = state;
    if (d != null) state = change(d).copyWith(dirty: true);
  }

  void setBoard(BoardType b) => _edit((d) => d.copyWith(
      board: b, cols: math.min(d.cols, b.maxPerSide), rows: math.min(d.rows, b.maxPerSide)));

  void setBlocks(int cols, int rows) => _edit((d) => d.copyWith(
      cols: cols.clamp(1, d.board.maxPerSide), rows: rows.clamp(1, d.board.maxPerSide)));

  void setComposition(Composition c) => _edit((d) => d.copyWith(composition: c));

  void setParams(ProcessParams p) => _edit((d) => d.copyWith(params: p));

  /// The whole of palette [id]; new works start from it too.
  Future<void> setPalette(String id) {
    _edit((d) => d.copyWith(paletteId: id, colorSetId: null));
    return ref.read(appFlagsProvider).write(kLastColorSetId, '');
  }

  /// Only the colors of [set]; new works start from it too.
  Future<void> setColorSet(ColorSet set) {
    _edit((d) => d.copyWith(paletteId: set.paletteId, colorSetId: set.id));
    return ref.read(appFlagsProvider).write(kLastColorSetId, '${set.id}');
  }

  /// Replaces the picture (background removal bakes its mask into the alpha); [png] is what gets saved.
  void setSource(RgbaImage source, Uint8List png) => _edit((d) => d.copyWith(source: source, sourcePng: png));

  /// Saves the draft (create or overwrite) and returns the project id.
  Future<int> save({required BeadGrid grid, required Palette palette, String? name}) async {
    final d = state!;
    final store = ref.read(projectStoreProvider);
    final thumb = await thumbnailPng(grid, palette);
    final int id;
    var savedName = d.name;
    if (d.projectId != null) {
      id = d.projectId!;
      await store.update(id, setup: d.setup, grid: grid, thumbnailPng: thumb);
    } else {
      savedName = validProjectName(
          (name == null || name.trim().isEmpty) ? defaultProjectName(DateTime.now()) : name);
      id = await store.create(
          name: savedName, setup: d.setup, sourcePng: d.sourcePng, grid: grid, thumbnailPng: thumb);
    }
    // Keep edits made while saving (state may have moved on).
    final now = state;
    if (now != null && identical(now, d)) {
      state = d.copyWith(projectId: id, name: savedName, dirty: false);
    } else if (now != null) {
      state = now.copyWith(projectId: id, name: savedName);
    }
    return id;
  }

  void clear() => state = null;
}

final draftProvider = NotifierProvider<DraftNotifier, Draft?>(DraftNotifier.new);
