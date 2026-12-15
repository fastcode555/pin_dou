import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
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
}
