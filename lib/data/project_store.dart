import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../core/boards/board_layout.dart';
import '../core/boards/progress.dart';
import '../core/grid/bead_grid.dart';
import '../core/grid/grid_codec.dart';
import '../core/imaging/compose.dart';
import '../core/imaging/params.dart';
import '../core/imaging/params_json.dart';
import 'db/app_database.dart';

const int maxProjectNameLength = 40;
const _sourceFile = 'source.png';
const _gridFile = 'grid.bin';
const _thumbFile = 'thumb.png';
const _copySuffix = ' 副本';

class ProjectSetup {
  final String paletteId;
  final BoardType board;
  final int cols;
  final int rows;
  final ProcessParams params;
  final Composition composition;

  /// The color set the pattern was limited to; null for the whole palette.
  final int? colorSetId;

  const ProjectSetup({
    required this.paletteId,
    required this.board,
    required this.cols,
    required this.rows,
    required this.params,
    required this.composition,
    this.colorSetId,
  });

  ProjectSetup copyWith({int? colorSetId}) => ProjectSetup(
      paletteId: paletteId,
      board: board,
      cols: cols,
      rows: rows,
      params: params,
      composition: composition,
      colorSetId: colorSetId ?? this.colorSetId);
}

/// The params column also carries the color set id, so no table change was needed for it.
String _paramsJson(ProjectSetup s) =>
    jsonEncode({...paramsToJson(s.params), if (s.colorSetId != null) 'colorSetId': s.colorSetId});

class ProjectSummary {
  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String paletteId;
  final BoardType board;
  final int cols;
  final int rows;

  /// Absolute path resolved against the current storage root; may not exist.
  final File thumbnail;

  const ProjectSummary({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.paletteId,
    required this.board,
    required this.cols,
    required this.rows,
    required this.thumbnail,
  });
}

/// One project as the project, editor and bead pages need it.
class ProjectInfo {
  final int id;
  final String name;
  final String paletteId;
  final BoardType board;
  final int cols;
  final int rows;
  final bool hasManualEdits;
  final BoardProgress progress;
  final DateTime updatedAt;

  const ProjectInfo({
    required this.id,
    required this.name,
    required this.paletteId,
    required this.board,
    required this.cols,
    required this.rows,
    required this.hasManualEdits,
    required this.progress,
    required this.updatedAt,
  });

  BoardLayout get layout => progress.layout;
}

/// A project with its pattern loaded.
class ProjectDetail {
  final ProjectInfo info;
  final BeadGrid grid;

  const ProjectDetail(this.info, this.grid);
}

BoardType _boardFor(int pegs) =>
    BoardType.values.firstWhere((b) => b.pegs == pegs, orElse: () => BoardType.pegs52);

/// Trimmed project name; throws [ArgumentError] when empty or too long.
String validProjectName(String name) {
  final n = name.trim();
  if (n.isEmpty || n.length > maxProjectNameLength) {
    throw ArgumentError.value(name, 'name', '名称不能为空，且不超过 $maxProjectNameLength 个字');
  }
  return n;
}

/// Projects: metadata in the database, files under `<root>/projects/<id>/`.
/// The database stores only file names relative to that directory.
class ProjectStore {
  final AppDatabase db;
  final Directory root;
  DateTime _lastStamp = DateTime.fromMillisecondsSinceEpoch(0);

  ProjectStore(this.db, this.root);

  /// Strictly increasing timestamps so "most recently changed" is well defined
  /// even for changes within the same millisecond.
  DateTime _now() {
    var t = DateTime.now();
    if (!t.isAfter(_lastStamp)) t = _lastStamp.add(const Duration(milliseconds: 1));
    return _lastStamp = t;
  }

  Directory projectDir(int id) => Directory(p.join(root.path, 'projects', '$id'));

  File _file(int id, String name) => File(p.join(projectDir(id).path, name));

  File sourceFile(int id) => _file(id, _sourceFile);

  Stream<List<ProjectSummary>> watchAll() {
    final q = db.select(db.projects)
      ..orderBy([
        (t) => OrderingTerm.desc(t.updatedAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return q.watch().map((rows) => [
          for (final r in rows)
            ProjectSummary(
              id: r.id,
              name: r.name,
              createdAt: r.createdAt,
              updatedAt: r.updatedAt,
              paletteId: r.paletteId,
              board: _boardFor(r.boardPegs),
              cols: r.cols,
              rows: r.rows,
              thumbnail: _file(r.id, r.thumbnailFile),
            ),
        ]);
  }

  /// The project's metadata as it changes; null once it is deleted. A row
  /// whose boards are out of range is reported as an [ArgumentError].
  Stream<ProjectInfo?> watchInfo(int id) =>
      (db.select(db.projects)..where((t) => t.id.equals(id))).watchSingleOrNull().map((r) {
        if (r == null) return null;
        final board = BoardType.values.where((b) => b.pegs == r.boardPegs).firstOrNull ??
            (throw ArgumentError.value(r.boardPegs, 'boardPegs', 'unknown board type'));
        final layout = BoardLayout(board, cols: r.cols, rows: r.rows);
        return ProjectInfo(
          id: r.id,
          name: r.name,
          paletteId: r.paletteId,
          board: board,
          cols: r.cols,
          rows: r.rows,
          hasManualEdits: r.hasManualEdits,
          progress: BoardProgress.fromJson(r.progressJson, layout),
          updatedAt: r.updatedAt,
        );
      });

  Future<int> create({
    required String name,
    required ProjectSetup setup,
    required Uint8List sourcePng,
    required BeadGrid grid,
    required Uint8List thumbnailPng,
  }) async {
    final now = _now();
    // One transaction: watchers see the project only once its files exist, and
    // a failed write leaves no row behind.
    return db.transaction(() async {
      final id = await db.into(db.projects).insert(ProjectsCompanion.insert(
            name: validProjectName(name),
            createdAt: now,
            updatedAt: now,
            paletteId: setup.paletteId,
            boardPegs: setup.board.pegs,
            cols: setup.cols,
            rows: setup.rows,
            paramsJson: _paramsJson(setup),
            compositionJson: jsonEncode(compositionToJson(setup.composition)),
            sourceFile: _sourceFile,
            gridFile: _gridFile,
            thumbnailFile: _thumbFile,
          ));
      await projectDir(id).create(recursive: true);
      await _file(id, _sourceFile).writeAsBytes(sourcePng);
      await _file(id, _gridFile).writeAsBytes(encodeGrid(grid));
      await _file(id, _thumbFile).writeAsBytes(thumbnailPng);
      return id;
    });
  }

  Future<Project> _row(int id) =>
      (db.select(db.projects)..where((t) => t.id.equals(id))).getSingle();

  Future<BeadGrid> loadGrid(int id) async {
    final row = await _row(id);
    return decodeGrid(await _file(id, row.gridFile).readAsBytes());
  }

  /// Name, setup and source image bytes, for re-tuning a saved project.
  Future<({String name, ProjectSetup setup, Uint8List sourcePng})> loadForEditing(int id) async {
    final row = await _row(id);
    final params = jsonDecode(row.paramsJson) as Map<String, Object?>;
    return (
      name: row.name,
      setup: ProjectSetup(
        paletteId: row.paletteId,
        board: _boardFor(row.boardPegs),
        cols: row.cols,
        rows: row.rows,
        params: paramsFromJson(params),
        composition: compositionFromJson(jsonDecode(row.compositionJson) as Map<String, Object?>),
        colorSetId: (params['colorSetId'] as num?)?.toInt(),
      ),
      sourcePng: await _file(id, row.sourceFile).readAsBytes(),
    );
  }

  /// Replaces the generated pattern. Progress no longer matches the new grid, so it is
  /// cleared (design §8.1); the source image is kept.
  Future<void> update(int id,
      {required ProjectSetup setup, required BeadGrid grid, required Uint8List thumbnailPng}) {
    return _replaceFiles(id, grid: grid, thumbnailPng: thumbnailPng, change: (row, now) {
      return ProjectsCompanion(
        paletteId: Value(setup.paletteId),
        boardPegs: Value(setup.board.pegs),
        cols: Value(setup.cols),
        rows: Value(setup.rows),
        paramsJson: Value(_paramsJson(setup)),
        compositionJson: Value(jsonEncode(compositionToJson(setup.composition))),
        hasManualEdits: const Value(false),
        progressJson: const Value('{}'),
        updatedAt: Value(now),
      );
    });
  }

  /// Stores a hand-edited pattern of the same boards. Marks on cells that
  /// changed are cleared; the rest of the progress is kept.
  Future<void> saveEdits(int id, {required BeadGrid grid, required Uint8List thumbnailPng}) {
    return _replaceFiles(id, grid: grid, thumbnailPng: thumbnailPng, change: (row, now) async {
      final layout = BoardLayout(_boardFor(row.boardPegs), cols: row.cols, rows: row.rows);
      var progress = BoardProgress.fromJson(row.progressJson, layout);
      BeadGrid? old;
      try {
        old = decodeGrid(await _file(id, row.gridFile).readAsBytes());
      } on Object {
        old = null;
      }
      if (old == null || old.width != grid.width || old.height != grid.height) {
        progress = BoardProgress(layout);
      } else {
        final before = old.cells, after = grid.cells;
        progress.clearGridCells([
          for (var i = 0; i < after.length; i++)
            if (after[i] != before[i]) i,
        ]);
      }
      return ProjectsCompanion(
        hasManualEdits: const Value(true),
        progressJson: Value(progress.toJson()),
        updatedAt: Value(now),
      );
    });
  }

  /// Stores beading progress. The project keeps its place in the list:
  /// marking beads is not editing it.
  Future<void> saveProgress(int id, BoardProgress progress) =>
      (db.update(db.projects)..where((t) => t.id.equals(id)))
          .write(ProjectsCompanion(progressJson: Value(progress.toJson())));

  /// Writes [grid] and [thumbnailPng] to new files, points the row at them
  /// (plus [change]) in one transaction, then removes the old files. A
  /// failure leaves the row and its old files as they were.
  Future<void> _replaceFiles(
    int id, {
    required BeadGrid grid,
    required Uint8List thumbnailPng,
    required FutureOr<ProjectsCompanion> Function(Project row, DateTime now) change,
  }) async {
    final now = _now();
    final stamp = now.millisecondsSinceEpoch;
    // Fresh names: image caches key on the path, and a half-written grid
    // never replaces the one the row points at.
    String fresh(String base, String ext, String current) {
      final name = '$base-$stamp.$ext';
      return name == current ? '$base-$stamp-b.$ext' : name;
    }

    String? gridName, thumbName;
    final Project old;
    try {
      old = await db.transaction(() async {
        final row = await _row(id);
        final companion = await change(row, now);
        final g = gridName = fresh('grid', 'bin', row.gridFile);
        final t = thumbName = fresh('thumb', 'png', row.thumbnailFile);
        await projectDir(id).create(recursive: true);
        await _file(id, g).writeAsBytes(encodeGrid(grid));
        await _file(id, t).writeAsBytes(thumbnailPng);
        await (db.update(db.projects)..where((t) => t.id.equals(id)))
            .write(companion.copyWith(gridFile: Value(g), thumbnailFile: Value(t)));
        return row;
      });
    } catch (_) {
      for (final name in [gridName, thumbName]) {
        if (name != null) await _deleteQuietly(id, name);
      }
      rethrow;
    }
    await _deleteQuietly(id, old.gridFile);
    await _deleteQuietly(id, old.thumbnailFile);
  }

  /// Replaces the thumbnail image only, under a fresh file name so image
  /// caches reload it; the project is not marked as changed.
  Future<void> writeThumbnail(int id, Uint8List png) async {
    final row = await _row(id);
    final stamp = _now().millisecondsSinceEpoch;
    var name = 'thumb-$stamp.png';
    if (name == row.thumbnailFile) name = 'thumb-$stamp-b.png';
    await _file(id, name).writeAsBytes(png);
    await (db.update(db.projects)..where((t) => t.id.equals(id))).write(ProjectsCompanion(thumbnailFile: Value(name)));
    await _deleteQuietly(id, row.thumbnailFile);
  }

  Future<void> _deleteQuietly(int id, String name) async {
    try {
      await _file(id, name).delete();
    } on FileSystemException {
      // Already gone: nothing to clean up.
    }
  }

  Future<void> rename(int id, String name) async {
    final n = validProjectName(name);
    await (db.update(db.projects)..where((t) => t.id.equals(id)))
        .write(ProjectsCompanion(name: Value(n), updatedAt: Value(_now())));
  }

  Future<int> duplicate(int id) async {
    final src = await _row(id);
    final maxBase = maxProjectNameLength - _copySuffix.length;
    final base = src.name.length > maxBase ? src.name.substring(0, maxBase) : src.name;
    final now = _now();
    final newId = await db.into(db.projects).insert(src
        .toCompanion(true)
        .copyWith(
          id: const Value.absent(),
          name: Value('$base$_copySuffix'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ));
    await projectDir(newId).create(recursive: true);
    for (final name in {src.sourceFile, src.gridFile, src.thumbnailFile, src.maskFile}) {
      if (name == null) continue;
      final f = _file(id, name);
      if (await f.exists()) await f.copy(_file(newId, name).path);
    }
    return newId;
  }

  Future<void> delete(int id) async {
    await (db.delete(db.projects)..where((t) => t.id.equals(id))).go();
    final dir = projectDir(id);
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
