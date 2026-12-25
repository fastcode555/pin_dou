import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/progress.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/data/db/app_database.dart';
import 'package:pin_dou/data/project_store.dart';

import '../helpers/fixtures.dart';

void main() {
  late Directory root;
  late AppDatabase db;
  late ProjectStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('pindou_store_');
    db = AppDatabase(NativeDatabase.memory());
    store = ProjectStore(db, root);
  });

  tearDown(() async {
    await db.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  Future<int> create(String name) => store.create(
        name: name,
        setup: testSetup(),
        sourcePng: tinyPng(),
        grid: BeadGrid(52, 52, 'mard-221')..set(0, 0, 5),
        thumbnailPng: tinyPng(),
      );

  test('create writes files with relative names', () async {
    final id = await create('小猫');
    expect(File(p.join(root.path, 'projects', '$id', 'grid.bin')).existsSync(), isTrue);
    expect(store.sourceFile(id).existsSync(), isTrue);
    final row =
        await (db.select(db.projects)..where((t) => t.id.equals(id))).getSingle();
    expect(row.gridFile, 'grid.bin');
    expect(row.sourceFile, 'source.png');
    expect(row.thumbnailFile, 'thumb.png');
    expect(row.boardPegs, 52);
    expect((await store.loadGrid(id)).at(0, 0), 5);
    final summary = (await store.watchAll().first).single;
    expect(summary.name, '小猫');
    expect(summary.board, BoardType.pegs52);
    expect((summary.cols, summary.rows), (1, 1));
    expect(summary.thumbnail.existsSync(), isTrue);
  });

  test('a new project is listed only once its files are written', () async {
    final seen = <bool>[];
    final sub = store.watchAll().listen((list) {
      for (final e in list) {
        seen.add(e.thumbnail.existsSync() && store.sourceFile(e.id).existsSync());
      }
    });
    await create('小猫');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await sub.cancel();
    expect(seen, isNotEmpty);
    expect(seen, everyElement(isTrue));
  });

  test('survives storage root moving (iOS update)', () async {
    final id = await create('小猫');
    final root2 = Directory('${root.path}_moved');
    root.renameSync(root2.path);
    addTearDown(() {
      if (root2.existsSync()) root2.deleteSync(recursive: true);
    });
    final moved = ProjectStore(db, root2);
    expect((await moved.loadGrid(id)).at(0, 0), 5);
    final summary = (await moved.watchAll().first).single;
    expect(summary.thumbnail.path.startsWith(root2.path), isTrue);
    expect(summary.thumbnail.existsSync(), isTrue);
  });

  test('watchAll orders by updatedAt desc', () async {
    final a = await create('A');
    await create('B');
    expect((await store.watchAll().first).map((s) => s.name), ['B', 'A']);
    await store.rename(a, 'A2');
    expect((await store.watchAll().first).map((s) => s.name), ['A2', 'B']);
  });

  test('rename validates and trims', () async {
    final id = await create('小猫');
    expect(() => store.rename(id, '  '), throwsArgumentError);
    expect(() => store.rename(id, 'x' * 41), throwsArgumentError);
    await store.rename(id, '  新名 ');
    expect((await store.watchAll().first).single.name, '新名');
    await store.rename(id, 'y' * 40);
    expect((await store.watchAll().first).single.name, 'y' * 40);
  });

  test('duplicate copies files and names copy', () async {
    final id = await create('小猫');
    final copy = await store.duplicate(id);
    expect(copy, isNot(id));
    final names = (await store.watchAll().first).map((s) => s.name).toSet();
    expect(names, {'小猫', '小猫 副本'});
    expect(File(p.join(store.projectDir(copy).path, 'grid.bin')).existsSync(), isTrue);
    expect((await store.loadGrid(copy)).at(0, 0), 5);
  });

  test('duplicate of a 40-char name stays within 40 chars', () async {
    final id = await create('n' * 40);
    final copy = await store.duplicate(id);
    final s = (await store.watchAll().first).firstWhere((s) => s.id == copy);
    expect(s.name.length, lessThanOrEqualTo(40));
    expect(s.name.endsWith(' 副本'), isTrue);
  });

  test('duplicate tolerates missing files', () async {
    final id = await create('小猫');
    File(p.join(store.projectDir(id).path, 'thumb.png')).deleteSync();
    final copy = await store.duplicate(id);
    expect(File(p.join(store.projectDir(copy).path, 'thumb.png')).existsSync(), isFalse);
    expect(File(p.join(store.projectDir(copy).path, 'grid.bin')).existsSync(), isTrue);
  });

  test('delete removes row and directory, tolerates missing dir', () async {
    final a = await create('A');
    final b = await create('B');
    await store.delete(a);
    expect(store.projectDir(a).existsSync(), isFalse);
    store.projectDir(b).deleteSync(recursive: true);
    await store.delete(b);
    expect(await store.watchAll().first, isEmpty);
  });

  test('loadForEditing returns setup and source bytes', () async {
    final setup = ProjectSetup(
      paletteId: 'mard-291',
      board: BoardType.pegs78,
      cols: 2,
      rows: 3,
      params: ProcessParams.forPreset(Preset.pet).copyWith(colorCount: 13),
      composition: const Composition(fit: FitMode.contain, zoom: 2, offsetX: 0.5, align: GridAlign.topLeft),
    );
    final source = Uint8List.fromList([9, 8, 7]);
    final id = await store.create(
        name: '小狗', setup: setup, sourcePng: source, grid: BeadGrid(156, 234, 'mard-291'), thumbnailPng: tinyPng());
    final loaded = await store.loadForEditing(id);
    expect(loaded.name, '小狗');
    expect(loaded.setup.paletteId, 'mard-291');
    expect(loaded.setup.board, BoardType.pegs78);
    expect((loaded.setup.cols, loaded.setup.rows), (2, 3));
    expect(loaded.setup.params, setup.params);
    expect(loaded.setup.composition, setup.composition);
    expect(loaded.sourcePng, source);
  });

  test('a project remembers the color set it was made with', () async {
    final id = await store.create(
        name: '小猫',
        setup: testSetup().copyWith(colorSetId: 7),
        sourcePng: tinyPng(),
        grid: BeadGrid(52, 52, 'mard-221'),
        thumbnailPng: tinyPng());
    expect((await store.loadForEditing(id)).setup.colorSetId, 7);
    await store.update(id, setup: testSetup(), grid: BeadGrid(52, 52, 'mard-221'), thumbnailPng: tinyPng());
    expect((await store.loadForEditing(id)).setup.colorSetId, isNull, reason: 'back to the whole palette');
  });

  test('update overwrites grid and thumbnail, resets progress, keeps source', () async {
    final id = await create('小猫');
    final other = await create('别的');
    await (db.update(db.projects)..where((t) => t.id.equals(id)))
        .write(const ProjectsCompanion(progressJson: Value('{"A1":"x"}'), hasManualEdits: Value(true)));
    final before = (await (db.select(db.projects)..where((t) => t.id.equals(id))).getSingle());
    final sourceBefore = store.sourceFile(id).readAsBytesSync();

    final grid = BeadGrid(104, 52, 'mard-221')..set(3, 3, 7);
    final thumb = Uint8List.fromList([42, 42]);
    await store.update(id, setup: testSetup(cols: 2), grid: grid, thumbnailPng: thumb);

    final row = await (db.select(db.projects)..where((t) => t.id.equals(id))).getSingle();
    expect(row.progressJson, '{}');
    expect(row.hasManualEdits, isFalse);
    expect(row.cols, 2);
    expect(row.updatedAt.isAfter(before.updatedAt), isTrue);
    expect((await store.loadGrid(id)).cells, grid.cells);
    final summary = (await store.watchAll().first).firstWhere((e) => e.id == id);
    expect(summary.thumbnail.readAsBytesSync(), thumb);
    // A fresh file name, so image caches keyed by path cannot show the old picture.
    expect(p.basename(summary.thumbnail.path), isNot('thumb.png'));
    expect(File(p.join(store.projectDir(id).path, 'thumb.png')).existsSync(), isFalse);
    expect(store.sourceFile(id).readAsBytesSync(), sourceBefore);
    final list = await store.watchAll().first;
    expect(list.first.id, id);
    expect(list.map((e) => e.id), contains(other));
  });

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Future<Project> row(int id) => (db.select(db.projects)..where((t) => t.id.equals(id))).getSingle();

  List<String> filesOf(int id, String prefix) => [
        for (final f in store.projectDir(id).listSync())
          if (p.basename(f.path).startsWith(prefix)) p.basename(f.path),
      ];

  test('saveEdits stores the grid and marks the project as edited', () async {
    final id = await create('小猫');
    final info = store.watchInfo(id);
    expect((await info.first)!.hasManualEdits, isFalse);
    final oldThumb = (await row(id)).thumbnailFile;
    final grid = BeadGrid(52, 52, 'mard-221')..set(1, 1, 9);
    await store.saveEdits(id, grid: grid, thumbnailPng: Uint8List.fromList([7, 7]));
    expect((await store.loadGrid(id)).cells, grid.cells);
    expect((await info.first)!.hasManualEdits, isTrue);
    final r = await row(id);
    expect(r.thumbnailFile, isNot(oldThumb));
    expect(File(p.join(store.projectDir(id).path, oldThumb)).existsSync(), isFalse);
    expect(File(p.join(store.projectDir(id).path, r.thumbnailFile)).readAsBytesSync(), [7, 7]);
  });

  test('saveEdits clears marks only on changed cells', () async {
    final id = await store.create(
      name: '两块',
      setup: testSetup(cols: 2),
      sourcePng: tinyPng(),
      grid: BeadGrid(104, 52, 'mard-221')..cells.fillRange(0, 104 * 52, 1),
      thumbnailPng: tinyPng(),
    );
    final layout = BoardLayout(BoardType.pegs52, cols: 2, rows: 1);
    await store.saveProgress(
        id,
        BoardProgress(layout)
          ..setPlaced('A1', 0, true)
          ..setPlaced('A1', 1, true)
          ..setPlaced('A2', 0, true));
    final grid = (await store.loadGrid(id))..set(0, 0, 2);
    await store.saveEdits(id, grid: grid, thumbnailPng: tinyPng());
    final progress = (await store.watchInfo(id).first)!.progress;
    expect(progress.isPlaced('A1', 0), isFalse);
    expect(progress.isPlaced('A1', 1), isTrue);
    expect(progress.isPlaced('A2', 0), isTrue);
  });

  test('grid writes go to a new file and remove the old one', () async {
    final id = await create('小猫');
    expect(filesOf(id, 'grid'), ['grid.bin']);
    final edited = BeadGrid(52, 52, 'mard-221')..set(2, 2, 3);
    await store.saveEdits(id, grid: edited, thumbnailPng: tinyPng());
    final afterEdit = (await row(id)).gridFile;
    expect(afterEdit, isNot('grid.bin'));
    expect(filesOf(id, 'grid'), [afterEdit]);
    expect((await store.loadGrid(id)).cells, edited.cells);

    final regenerated = BeadGrid(52, 52, 'mard-221')..set(4, 4, 6);
    await store.update(id, setup: testSetup(), grid: regenerated, thumbnailPng: tinyPng());
    final afterUpdate = (await row(id)).gridFile;
    expect(afterUpdate, isNot(afterEdit));
    expect(filesOf(id, 'grid'), [afterUpdate]);
    expect(filesOf(id, 'thumb'), hasLength(1));
    expect((await store.loadGrid(id)).cells, regenerated.cells);
  });

  test('saveProgress keeps the project where it is in the list', () async {
    final first = await create('一');
    final second = await create('二');
    final before = await row(first);
    await store.saveProgress(
        first, BoardProgress(BoardLayout(BoardType.pegs52, cols: 1, rows: 1))..setPlaced('A1', 5, true));
    final after = await row(first);
    expect(after.updatedAt, before.updatedAt);
    expect((await store.watchAll().first).map((e) => e.id), [second, first]);
    expect((await store.watchInfo(first).first)!.progress.isPlaced('A1', 5), isTrue);
  });

  test('watchInfo describes the project', () async {
    final id = await create('小猫');
    final info = (await store.watchInfo(id).first)!;
    expect(info.id, id);
    expect(info.name, '小猫');
    expect(info.paletteId, 'mard-221');
    expect(info.board, BoardType.pegs52);
    expect((info.cols, info.rows), (1, 1));
    expect(info.layout.gridWidth, 52);
    expect(info.progress.isEmpty, isTrue);
  });

  test('watchInfo emits null after delete', () async {
    final id = await create('小猫');
    final seen = <bool>[];
    final sub = store.watchInfo(id).listen((i) => seen.add(i == null));
    await until(() => seen.isNotEmpty);
    await store.delete(id);
    await until(() => seen.length == 2);
    await sub.cancel();
    expect(seen, [false, true]);
  });

  test('watchInfo reports a row with out-of-range boards as an error', () async {
    final id = await create('坏的');
    await (db.update(db.projects)..where((t) => t.id.equals(id)))
        .write(const ProjectsCompanion(boardPegs: Value(104), cols: Value(5)));
    await expectLater(store.watchInfo(id).first, throwsArgumentError);
    await (db.update(db.projects)..where((t) => t.id.equals(id)))
        .write(const ProjectsCompanion(boardPegs: Value(60), cols: Value(1)));
    await expectLater(store.watchInfo(id).first, throwsArgumentError);
  });
}
