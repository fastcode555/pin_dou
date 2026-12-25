import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/app/providers.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/color/color_set.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/core/imaging/raster.dart';
import 'package:pin_dou/data/app_flags.dart';
import 'package:pin_dou/data/color_set_repository.dart';
import 'package:pin_dou/data/project_store.dart';
import 'package:pin_dou/data/settings_repository.dart';
import 'package:pin_dou/features/common/image_codec.dart';
import 'package:pin_dou/features/create/draft.dart';

import '../helpers/app_harness.dart';
import '../helpers/images.dart';

void main() {
  late TestEnv env;
  late ProviderContainer c;

  setUp(() {
    env = TestEnv();
    c = env.container();
  });

  tearDown(() async {
    c.dispose();
    await env.dispose();
  });

  Future<void> start(WidgetTester t, RgbaImage img) async {
    await t.runAsync(() async {
      await c.read(draftProvider.notifier).start(source: img, sourcePng: await encodePng(img));
    });
  }

  Draft draft() => c.read(draftProvider)!;

  testWidgets('start uses settings defaults and picks blocks by aspect', (t) async {
    await t.runAsync(() => SettingsRepository(env.db).save(AppSettings.defaults
        .copyWith(defaultBoard: BoardType.pegs78, defaultPaletteId: 'mard-291')));
    await start(t, solidImage(300, 100, 0xFF112233));
    expect(draft().board, BoardType.pegs78);
    expect(draft().paletteId, 'mard-291');
    expect((draft().cols, draft().rows), (2, 1));
    expect(draft().dirty, isTrue);
    expect(draft().projectId, isNull);
    expect(draft().composition, const Composition());
    expect(draft().params, ProcessParams.forPreset(Preset.portrait));

    await start(t, solidImage(100, 300, 0xFF112233));
    expect((draft().cols, draft().rows), (1, 2));
    await start(t, solidImage(100, 100, 0xFF112233));
    expect((draft().cols, draft().rows), (1, 1));
  });

  testWidgets('setBoard clamps blocks to the new maxPerSide', (t) async {
    await start(t, solidImage(100, 100, 0xFF112233));
    final n = c.read(draftProvider.notifier)..setBlocks(6, 5);
    expect((draft().cols, draft().rows), (6, 5));
    n.setBoard(BoardType.pegs104);
    expect((draft().cols, draft().rows), (3, 3));
    n.setBlocks(9, 0);
    expect((draft().cols, draft().rows), (3, 1));
  });

  testWidgets('save creates then updates the same project', (t) async {
    await start(t, solidImage(40, 40, 0xFF112233));
    final palette = (await t.runAsync(() => c.read(paletteProvider('mard-221').future)))!;
    final grid = BeadGrid(52, 52, 'mard-221')..set(0, 0, 1);
    final id = (await t.runAsync(() => c.read(draftProvider.notifier).save(grid: grid, palette: palette)))!;
    var list = (await t.runAsync(() => c.read(projectStoreProvider).watchAll().first))!;
    expect(list.single.id, id);
    expect(list.single.name, startsWith('拼豆 '));
    expect(draft().dirty, isFalse);
    expect(draft().projectId, id);

    c.read(draftProvider.notifier).setParams(ProcessParams.forPreset(Preset.scenery));
    expect(draft().dirty, isTrue);
    final again = (await t.runAsync(() => c.read(draftProvider.notifier).save(grid: grid, palette: palette)))!;
    expect(again, id);
    list = (await t.runAsync(() => c.read(projectStoreProvider).watchAll().first))!;
    expect(list.length, 1);
    expect(list.single.thumbnail.existsSync(), isTrue);
  });

  testWidgets('save uses the given name', (t) async {
    await start(t, solidImage(40, 40, 0xFF112233));
    final palette = (await t.runAsync(() => c.read(paletteProvider('mard-221').future)))!;
    await t.runAsync(() => c
        .read(draftProvider.notifier)
        .save(grid: BeadGrid(52, 52, 'mard-221'), palette: palette, name: '小熊'));
    final list = (await t.runAsync(() => c.read(projectStoreProvider).watchAll().first))!;
    expect(list.single.name, '小熊');
  });

  testWidgets('save stores the trimmed name', (t) async {
    await start(t, solidImage(40, 40, 0xFF112233));
    final palette = (await t.runAsync(() => c.read(paletteProvider('mard-221').future)))!;
    await t.runAsync(() => c
        .read(draftProvider.notifier)
        .save(grid: BeadGrid(52, 52, 'mard-221'), palette: palette, name: '  猫  '));
    expect(draft().name, '猫');
    final list = (await t.runAsync(() => c.read(projectStoreProvider).watchAll().first))!;
    expect(list.single.name, '猫');
  });

  testWidgets('open rejects out-of-range board counts', (t) async {
    final png = (await t.runAsync(() => encodePng(solidImage(8, 8, 0xFF112233))))!;
    final id = (await t.runAsync(() => c.read(projectStoreProvider).create(
          name: '越界',
          setup: ProjectSetup(
            paletteId: 'mard-221',
            board: BoardType.pegs104,
            cols: 4,
            rows: 1,
            params: ProcessParams.forPreset(Preset.cartoon),
            composition: const Composition(),
          ),
          sourcePng: png,
          grid: BeadGrid(416, 104, 'mard-221'),
          thumbnailPng: png,
        )))!;
    Object? error;
    await t.runAsync(() async {
      try {
        await c.read(draftProvider.notifier).open(id);
      } catch (e) {
        error = e;
      }
    });
    expect(error, isA<ArgumentError>());
    expect(c.read(draftProvider), isNull);
  });

  testWidgets('open restores a saved project', (t) async {
    await start(t, solidImage(60, 40, 0xFF112233));
    final n = c.read(draftProvider.notifier)
      ..setBoard(BoardType.pegs104)
      ..setBlocks(1, 1)
      ..setPalette('mard-291')
      ..setParams(ProcessParams.forPreset(Preset.pet))
      ..setComposition(const Composition(fit: FitMode.contain));
    final Palette palette = (await t.runAsync(() => c.read(paletteProvider('mard-291').future)))!;
    final id = (await t.runAsync(() => n.save(grid: BeadGrid(104, 104, 'mard-291'), palette: palette)))!;
    n.clear();
    expect(c.read(draftProvider), isNull);

    await t.runAsync(() => n.open(id));
    final d = draft();
    expect(d.projectId, id);
    expect(d.board, BoardType.pegs104);
    expect((d.cols, d.rows), (1, 1));
    expect(d.paletteId, 'mard-291');
    expect(d.params.preset, Preset.pet);
    expect(d.composition.fit, FitMode.contain);
    expect((d.source.width, d.source.height), (60, 40));
    expect(d.dirty, isFalse);
  });

  testWidgets('a new work starts from the color set last used', (t) async {
    final id = (await t.runAsync(() async {
      final id = await ColorSetRepository(env.db).create(name: '小盒', paletteId: 'mard-291', codes: ['A1']);
      await AppFlags(env.db).write(kLastColorSetId, '$id');
      return id;
    }))!;
    await start(t, solidImage(100, 100, 0xFF112233));
    expect(draft().colorSetId, id);
    expect(draft().paletteId, 'mard-291');
    expect(draft().setup.colorSetId, id);
  });

  testWidgets('a deleted last-used color set is passed over', (t) async {
    await t.runAsync(() => AppFlags(env.db).write(kLastColorSetId, '99'));
    await start(t, solidImage(100, 100, 0xFF112233));
    expect(draft().colorSetId, isNull);
    expect(draft().paletteId, 'mard-221');
  });

  testWidgets('choosing a color set or a whole palette switches colors and is remembered', (t) async {
    await start(t, solidImage(100, 100, 0xFF112233));
    final n = c.read(draftProvider.notifier);
    const box = ColorSet(id: 4, name: '小盒', paletteId: 'mard-291', codes: ['A1']);
    await t.runAsync(() => n.setColorSet(box));
    expect((draft().paletteId, draft().colorSetId, draft().dirty), ('mard-291', 4, true));
    expect(await t.runAsync(() => AppFlags(env.db).read(kLastColorSetId)), '4');
    await t.runAsync(() => n.setPalette('mard-221'));
    expect((draft().paletteId, draft().colorSetId), ('mard-221', null));
    expect(await t.runAsync(() => AppFlags(env.db).read(kLastColorSetId)), '');
  });

  testWidgets('a re-tuned project keeps its color set', (t) async {
    await start(t, solidImage(60, 40, 0xFF112233));
    final n = c.read(draftProvider.notifier);
    await t.runAsync(() => n.setColorSet(const ColorSet(id: 4, name: '小盒', paletteId: 'mard-221', codes: ['A1'])));
    final Palette palette = (await t.runAsync(() => c.read(paletteProvider('mard-221').future)))!;
    final id = (await t.runAsync(() => n.save(grid: BeadGrid(52, 52, 'mard-221'), palette: palette)))!;
    n.clear();
    await t.runAsync(() => n.open(id));
    expect(draft().colorSetId, 4);
  });
}
