import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../core/boards/board_layout.dart';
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

  const ProjectSetup({
    required this.paletteId,
    required this.board,
    required this.cols,
    required this.rows,
    required this.params,
    required this.composition,
  });
}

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
            paramsJson: jsonEncode(paramsToJson(setup.params)),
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
    return (
      name: row.name,
      setup: ProjectSetup(
        paletteId: row.paletteId,
        board: _boardFor(row.boardPegs),
        cols: row.cols,
        rows: row.rows,
        params: paramsFromJson(jsonDecode(row.paramsJson) as Map<String, Object?>),
        composition: compositionFromJson(jsonDecode(row.compositionJson) as Map<String, Object?>),
      ),
      sourcePng: await _file(id, row.sourceFile).readAsBytes(),
    );
  }

  /// Replaces the generated pattern. Progress no longer matches the new grid, so it is
  /// cleared (design §8.1); the source image is kept.
  Future<void> update(int id,
      {required ProjectSetup setup, required BeadGrid grid, required Uint8List thumbnailPng}) async {
    final row = await _row(id);
    final now = _now();
    // New thumbnail name: image caches key on the path and would keep showing
    // the old picture.
    var thumbName = 'thumb-${now.millisecondsSinceEpoch}.png';
    if (thumbName == row.thumbnailFile) thumbName = 'thumb-${now.millisecondsSinceEpoch}-b.png';
    await projectDir(id).create(recursive: true);
    await _file(id, row.gridFile).writeAsBytes(encodeGrid(grid));
    await _file(id, thumbName).writeAsBytes(thumbnailPng);
    await (db.update(db.projects)..where((t) => t.id.equals(id))).write(ProjectsCompanion(
      thumbnailFile: Value(thumbName),
      paletteId: Value(setup.paletteId),
      boardPegs: Value(setup.board.pegs),
      cols: Value(setup.cols),
      rows: Value(setup.rows),
      paramsJson: Value(jsonEncode(paramsToJson(setup.params))),
      compositionJson: Value(jsonEncode(compositionToJson(setup.composition))),
      hasManualEdits: const Value(false),
      progressJson: const Value('{}'),
      updatedAt: Value(now),
    ));
    try {
      await _file(id, row.thumbnailFile).delete();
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
