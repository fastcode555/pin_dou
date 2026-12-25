import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/app/providers.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/data/app_flags.dart';
import 'package:pin_dou/data/color_set_repository.dart';
import 'package:pin_dou/data/project_store.dart';
import 'package:pin_dou/features/samples/sample_seeder.dart';

import '../helpers/app_harness.dart';

/// Serves assets straight from the repo, optionally pretending some are missing.
class _DiskBundle extends CachingAssetBundle {
  final Set<String> missing;

  _DiskBundle({this.missing = const {}});

  @override
  Future<ByteData> load(String key) async {
    if (missing.contains(key)) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(File(key).readAsBytesSync());
  }
}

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

  Future<void> seed([AssetBundle? bundle]) =>
      seedSamples(store: store, bundle: bundle ?? _DiskBundle(), palette: (_) async => palette, flags: flags);

  Future<List<ProjectSummary>> all() => store.watchAll().first;

  // Widget tests: thumbnails are drawn with dart:ui.
  testWidgets('seeds 猫头鹰 and 小猫 once, recording their ids', (t) async {
    await t.runAsync(() async {
      await seed();
      final list = await all();
      expect(list.map((p) => p.name), containsAll(['猫头鹰', '小猫']));
      final ids = {for (final p in list) p.name: p.id};
      expect(await flags.read(kSamplesSeeded), '1');
      expect(await flags.read(kSampleProjectIds), '${ids['猫头鹰']},${ids['小猫']}');
      for (final p in list) {
        expect(p.thumbnail.readAsBytesSync().sublist(1, 4), ascii.encode('PNG'));
      }
      await seed();
      expect((await all()).length, 2);
    });
  });

  testWidgets('deleted samples do not come back', (t) async {
    await t.runAsync(() async {
      await seed();
      for (final p in await all()) {
        await store.delete(p.id);
      }
      await seed();
      expect(await all(), isEmpty);
    });
  });

  testWidgets('a missing asset leaves no project and no flag', (t) async {
    await t.runAsync(() async {
      await seed(_DiskBundle(missing: {'assets/samples/kitten.grid'}));
      expect(await all(), isEmpty, reason: 'the owl made before the failure is removed again');
      expect(await flags.read(kSamplesSeeded), isNull);
      expect(await flags.read(kSampleProjectIds), isNull);
    });
  });

  testWidgets('sample grids are 52×52 and use the bundled palette', (t) async {
    await t.runAsync(() async {
      await seed();
      for (final p in await all()) {
        final grid = await store.loadGrid(p.id);
        expect((grid.width, grid.height), (52, 52));
        expect(p.paletteId, 'mard-221');
        expect((p.board, p.cols, p.rows), (BoardType.pegs52, 1, 1));
        expect(grid.filledCount, greaterThan(52 * 52 ~/ 2));
      }
    });
  });

  testWidgets('startup work seeds the samples, then redraws thumbnails', (t) async {
    final real = TestEnv(seedSamples: true);
    final container = real.container();
    await t.runAsync(() async {
      await container.read(startupTasksProvider)();
      final names = (await ProjectStore(real.db, real.root).watchAll().first).map((p) => p.name);
      expect(names, containsAll(['猫头鹰', '小猫']));
      expect(await AppFlags(real.db).read(kSamplesSeeded), '1');
      expect(await AppFlags(real.db).read(kThumbStyle), kThumbStyleVersion);
      expect((await ColorSetRepository(real.db).all()).single.name, '我的 48 色');
      container.dispose();
      await real.dispose();
    });
  });

  test('the sample assets are registered and small', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final list = jsonDecode(await rootBundle.loadString('assets/samples/samples.json')) as List;
    expect(list.map((e) => e['name']), ['猫头鹰', '小猫']);
    final bytes = Directory('assets/samples')
        .listSync()
        .whereType<File>()
        .fold<int>(0, (sum, f) => sum + f.lengthSync());
    expect(bytes, lessThanOrEqualTo(300 * 1024));
  });
}
