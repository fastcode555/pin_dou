import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/data/app_flags.dart';
import 'package:pin_dou/data/project_store.dart';
import 'package:pin_dou/features/common/thumbnail_migration.dart';

import '../helpers/app_harness.dart';
import '../helpers/projects.dart';

void main() {
  late TestEnv env;
  late ProjectStore store;
  late AppFlags flags;
  final palette = Palette.fromJson(jsonDecode(File('assets/palettes/mard-221.json').readAsStringSync()));

  setUp(() {
    env = TestEnv();
    store = ProjectStore(env.db, env.root);
    flags = AppFlags(env.db);
  });
  tearDown(() => env.dispose());

  Future<List<File>> thumbs() async => [for (final p in await store.watchAll().first) p.thumbnail];

  Future<void> migrate() => migrateThumbnails(store: store, palette: (_) async => palette, flags: flags);

  // Widget tests are needed: thumbnails are drawn with dart:ui.
  testWidgets('rewrites every thumbnail as beads and marks the style', (t) async {
    await t.runAsync(() async {
      await seedProject(env, name: 'a');
      await seedProject(env, name: 'b');
      final before = await thumbs();
      await migrate();
      final after = await thumbs();
      expect(after.length, 2);
      for (var i = 0; i < 2; i++) {
        expect(after[i].path, isNot(before[i].path), reason: 'a fresh file, so image caches reload');
        expect(after[i].readAsBytesSync().sublist(1, 4), ascii.encode('PNG'));
        expect(after[i].lengthSync(), greaterThan(realPng.length));
        expect(before[i].existsSync(), isFalse, reason: 'the old file is removed');
      }
      expect(await flags.read(kThumbStyle), kThumbStyleVersion);
    });
  });

  testWidgets('a project with a missing grid is skipped; the rest still migrate', (t) async {
    await t.runAsync(() async {
      final broken = await seedProject(env, name: 'broken');
      await seedProject(env, name: 'fine');
      for (final f in store.projectDir(broken).listSync()) {
        if (f.path.contains('grid')) f.deleteSync();
      }
      await migrate();
      final all = await store.watchAll().first;
      final fine = all.firstWhere((p) => p.name == 'fine');
      expect(fine.thumbnail.lengthSync(), greaterThan(realPng.length));
      expect(await flags.read(kThumbStyle), kThumbStyleVersion);
    });
  });

  testWidgets('thumbnails from the first bead style (2, up to 1248 px) are redrawn smaller', (t) async {
    await t.runAsync(() async {
      await seedProject(env);
      await flags.write(kThumbStyle, '2');
      final before = await thumbs();
      await migrate();
      expect((await thumbs()).single.path, isNot(before.single.path));
      expect(await flags.read(kThumbStyle), '3');
    });
  });

  testWidgets('runs only once', (t) async {
    await t.runAsync(() async {
      await seedProject(env);
      await migrate();
      final first = await thumbs();
      await migrate();
      expect((await thumbs()).single.path, first.single.path);
    });
  });
}
