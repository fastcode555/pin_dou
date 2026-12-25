import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/features/common/adaptive.dart';
import 'package:pin_dou/features/generate/param_panel.dart';
import 'package:pin_dou/app/providers.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/core/imaging/raster.dart';
import 'package:pin_dou/data/color_set_repository.dart';
import 'package:pin_dou/data/inventory_repository.dart';
import 'package:pin_dou/data/project_store.dart';
import 'package:pin_dou/core/imaging/generation.dart';
import 'package:pin_dou/features/common/format.dart';
import 'package:pin_dou/features/common/image_codec.dart';
import 'package:pin_dou/features/create/draft.dart';
import 'package:pin_dou/features/generate/compare_view.dart';
import 'package:pin_dou/features/generate/generate_page.dart';

import 'package:pin_dou/features/common/candy/candy_button.dart';
import 'package:pin_dou/features/common/candy/candy_card.dart';
import '../helpers/app_harness.dart';
import '../helpers/images.dart';

class _SpyGenerator extends DirectGridGenerator {
  bool disposed = false;

  @override
  Future<void> dispose() {
    disposed = true;
    return super.dispose();
  }
}

void main() {
  late TestEnv env;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
  });

  /// Lets assets / drift streams load (real time), then fires the 150ms debounce
  /// (fake time); DirectGridGenerator finishes synchronously in a microtask.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await t.pump(const Duration(milliseconds: 200));
      await t.pumpAndSettle();
    }
  }

  /// Saving does real file I/O, which advances one step per real-time slice.
  Future<void> settleUntilLeft(WidgetTester t) async {
    for (var i = 0; i < 60 && find.byType(GeneratePage).evaluate().isNotEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await settle(t);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    Debouncer.instance.resetForTest();
    await t.tap(f);
    await settle(t);
  }

  ProviderContainer container(WidgetTester t) =>
      ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

  Draft? draft(WidgetTester t) => container(t).read(draftProvider);

  /// A new draft reaches the generate page from the size step, as in the app.
  Future<void> openGenerate(WidgetTester t,
      {RgbaImage? img, String route = '/create/generate?from=size', Size? window}) async {
    if (window != null) {
      t.setWindowSize(window);
    } else {
      await t.binding.setSurfaceSize(const Size(800, 1700));
    }
    await t.pumpWidget(env.app());
    await settle(t);
    final image = img ?? quadImage(64, 64);
    final png = (await t.runAsync(() => encodePng(image)))!;
    final started = container(t).read(draftProvider.notifier).start(source: image, sourcePng: png);
    await settle(t);
    await started;
    GoRouter.of(t.element(find.byType(Scaffold).first)).push(route);
    await settle(t);
  }

  CandyButton saveButton(WidgetTester t) => t.widget<CandyButton>(find.widgetWithText(CandyButton, '保存'));

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  testWidgets('the parameter groups sit on candy cards and smoothing is chips', (t) async {
    await openGenerate(t);
    expect(find.ancestor(of: find.text('颜色数'), matching: find.byType(CandyCard)), findsOneWidget);
    expect(find.ancestor(of: find.text('轮廓'), matching: find.byType(CandyCard)), findsOneWidget);
    expect(find.ancestor(of: find.text('强'), matching: find.byType(ChoiceChip)), findsOneWidget);
    expect(find.widgetWithText(CandyButton, '保存'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('the pattern side shows beads, revealed the first time and faded after', (t) async {
    await openGenerate(t);
    var view = t.widget<CompareView>(find.byKey(const Key('compare-view')));
    // One 52-peg board: 52×52 cells at 960 ~/ 52 = 18 px a cell.
    expect(view.pattern!.width, 52 * 18);
    expect(view.reveal, isTrue);
    final (corner, middle) = (await t.runAsync(() async {
      final bytes = (await view.pattern!.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      int at(int x, int y) => bytes.getUint32((y * view.pattern!.width + x) * 4);
      return (at(0, 0), at(9, 9));
    }))!;
    expect(corner, 0xFFFFFFFF, reason: 'card white between beads');
    expect(middle, isNot(corner));
    expect(saveButton(t).onPressed, isNotNull, reason: 'usable while the pattern appears');

    final first = view.pattern;
    await tap(t, find.text('卡通'));
    for (var i = 0; i < 10 && identical(view.pattern, first); i++) {
      await settle(t);
      view = t.widget<CompareView>(find.byKey(const Key('compare-view')));
    }
    expect(view.pattern, isNot(same(first)));
    expect(view.reveal, isFalse);
    await tearDownApp(t);
  });

  testWidgets('generates on open and shows stats', (t) async {
    await openGenerate(t);
    expect(find.text('生成图纸'), findsOneWidget);
    expect(find.byKey(const Key('compare-view')), findsOneWidget);
    expect(find.textContaining('种颜色'), findsOneWidget);
    expect(saveButton(t).onPressed, isNotNull);
    await tearDownApp(t);
  });

  testWidgets('changing preset regenerates with preset params', (t) async {
    await openGenerate(t);
    await tap(t, find.text('卡通'));
    expect(draft(t)!.params, ProcessParams.forPreset(Preset.cartoon));
    expect(find.textContaining('种颜色'), findsOneWidget);
    expect(saveButton(t).onPressed, isNotNull);
    await tearDownApp(t);
  });

  testWidgets('majority and comic switches; the strength slider shows only while comic is on', (t) async {
    await openGenerate(t);
    expect(find.byKey(const Key('slider-comicStrength')), findsNothing);
    await tap(t, find.widgetWithText(SwitchListTile, '每格取多数色'));
    expect(draft(t)!.params.majority, isTrue);
    await tap(t, find.widgetWithText(SwitchListTile, '漫画线条'));
    expect(draft(t)!.params.comic, isTrue);
    expect(find.byKey(const Key('slider-comicStrength')), findsOneWidget);
    await t.drag(find.byKey(const Key('slider-comicStrength')), const Offset(200, 0));
    await settle(t);
    expect(draft(t)!.params.comicStrength, greaterThan(50));
    expect(find.textContaining('种颜色'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('only-owned with empty inventory warns and stays off', (t) async {
    await openGenerate(t);
    await tap(t, find.widgetWithText(SwitchListTile, '只用我有的颜色'));
    expect(find.text('库存里还没有这套色卡的颜色，先去「库存」勾选'), findsOneWidget);
    expect(draft(t)!.params.onlyOwned, isFalse);
    expect(find.textContaining('种颜色'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('only-owned uses owned colors only', (t) async {
    final inventory = InventoryRepository(env.db);
    await t.runAsync(() async {
      await inventory.setOwned('mard-221', 'A1', true);
      await inventory.setOwned('mard-221', 'H7', true);
    });
    await openGenerate(t);
    expect(find.textContaining(RegExp(r'用了 [3-9] 种颜色')), findsOneWidget); // quad image: 4 colors
    await tap(t, find.widgetWithText(SwitchListTile, '只用我有的颜色'));
    expect(draft(t)!.params.onlyOwned, isTrue);
    expect(find.textContaining(RegExp(r'用了 [12] 种颜色')), findsOneWidget);
    await tap(t, find.text('保存'));
    await tap(t, find.text('确定'));
    await settleUntilLeft(t);
    final grid = (await t.runAsync(() async {
      final store = ProjectStore(env.db, env.root);
      final list = await store.watchAll().first;
      return store.loadGrid(list.single.id);
    }))!;
    // Already loaded by the page (loading assets inside runAsync hangs).
    final palette = container(t).read(paletteProvider('mard-221')).requireValue;
    final allowed = {palette.indexOfCode('A1'), palette.indexOfCode('H7')};
    expect(grid.usedIndices, isNotEmpty);
    expect(grid.usedIndices.difference(allowed), isEmpty);
    await tearDownApp(t);
  });

  testWidgets('saving a new project opens its page', (t) async {
    await openGenerate(t);
    await tap(t, find.text('保存'));
    expect(find.text('作品名称'), findsOneWidget);
    await t.enterText(find.descendant(of: find.byType(CandyDialog), matching: find.byType(TextField)), '   ');
    await tap(t, find.text('确定'));
    expect(find.text('名称不能为空，且不超过 40 个字'), findsOneWidget);
    await t.enterText(find.descendant(of: find.byType(CandyDialog), matching: find.byType(TextField)), '小熊');
    await tap(t, find.text('确定'));
    await settleUntilLeft(t);
    await settle(t);
    expect(find.byType(GeneratePage), findsNothing);
    expect(find.byKey(const Key('page-project')), findsOneWidget);
    expect(find.text('小熊'), findsOneWidget);
    expect(find.text('已保存'), findsOneWidget);
    expect(draft(t), isNull);
    await tearDownApp(t);
  });

  testWidgets('only-owned with nothing owned in the switched palette shows guidance', (t) async {
    await t.runAsync(() => InventoryRepository(env.db).setOwned('mard-221', 'A1', true));
    await openGenerate(t);
    await tap(t, find.widgetWithText(SwitchListTile, '只用我有的颜色'));
    expect(draft(t)!.params.onlyOwned, isTrue);
    await tap(t, find.text(paletteLabel('mard-291')));
    expect(draft(t)!.paletteId, 'mard-291');
    expect(find.text('库存里还没有这套色卡的颜色，先去「库存」勾选'), findsOneWidget);
    expect(find.textContaining('库存里没有该色卡的颜色'), findsNothing);
    expect(saveButton(t).onPressed, isNull);
    await tearDownApp(t);
  });

  testWidgets('color sets are offered beside the palettes; one limits the pattern to its colors', (t) async {
    final id = (await t.runAsync(
        () => ColorSetRepository(env.db).create(name: '小盒', paletteId: 'mard-221', codes: ['A1', 'H7'])))!;
    await openGenerate(t);
    expect(find.textContaining(RegExp(r'用了 [3-9] 种颜色')), findsOneWidget); // quad image: 4 colors
    await tap(t, find.text('小盒 · 2 色'));
    expect(draft(t)!.colorSetId, id);
    expect(find.textContaining(RegExp(r'用了 [12] 种颜色')), findsOneWidget);
    await tap(t, find.text(paletteLabel('mard-221')));
    expect(draft(t)!.colorSetId, isNull);
    expect(find.textContaining(RegExp(r'用了 [3-9] 种颜色')), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('leaving the last generate page releases the background generator', (t) async {
    await t.runAsync(env.dispose);
    final spy = _SpyGenerator();
    env = TestEnv(
      generatorOverride: gridGeneratorProvider.overrideWith((ref) {
        ref.onDispose(spy.dispose);
        return spy;
      }),
    );
    await openGenerate(t, route: '/create/size');
    await tap(t, find.text('下一步'));
    expect(find.byType(GeneratePage), findsOneWidget);
    expect(spy.disposed, isFalse);
    await t.tapBack();
    await settle(t);
    expect(find.byType(GeneratePage), findsNothing);
    expect(spy.disposed, isTrue);
    await tearDownApp(t);
  });

  testWidgets('back to the size step does not ask', (t) async {
    await openGenerate(t, route: '/create/size');
    await tap(t, find.text('下一步'));
    expect(find.byType(GeneratePage), findsOneWidget);
    await t.tapBack();
    await settle(t);
    expect(find.text('放弃这个新作品？'), findsNothing);
    expect(find.text('尺寸与构图'), findsOneWidget);
    expect(draft(t), isNotNull);
    await tearDownApp(t);
  });

  testWidgets('size button returns to the same generate page', (t) async {
    await openGenerate(t);
    await tap(t, find.text('尺寸'));
    expect(find.text('尺寸与构图'), findsOneWidget);
    await tap(t, find.text('下一步'));
    expect(find.byType(GeneratePage, skipOffstage: false), findsOneWidget);
    expect(find.text('生成图纸'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('save is disabled while a newer request is pending', (t) async {
    await openGenerate(t);
    expect(saveButton(t).onPressed, isNotNull);
    await t.drag(find.byKey(const Key('slider-colorCount')), const Offset(60, 0));
    await t.pump(const Duration(milliseconds: 50));
    expect(saveButton(t).onPressed, isNull);
    await settle(t);
    expect(saveButton(t).onPressed, isNotNull);
    await tearDownApp(t);
  });

  testWidgets('a wide window puts the parameters in a panel right of the comparison', (t) async {
    await openGenerate(t, window: const Size(1280, 800));
    expect(find.byType(TwoPane), findsOneWidget);
    expect(t.getTopLeft(find.byType(ParamPanel)).dx, greaterThan(920));
    expect(t.getTopLeft(find.widgetWithText(CandyButton, '保存')).dx, greaterThan(920));
    expect(t.getRect(find.byKey(const Key('compare-view'))).right, lessThanOrEqualTo(920));
    expect(t.getSize(find.byKey(const Key('compare-view'))).height, greaterThan(400));
    await tearDownApp(t);
  });
}
