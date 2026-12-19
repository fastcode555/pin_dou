import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/features/common/adaptive.dart';
import 'package:pin_dou/platform/platform_caps.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/sizing.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/raster.dart';
import 'package:pin_dou/features/common/format.dart';
import 'package:pin_dou/features/common/image_codec.dart';
import 'package:pin_dou/features/create/draft.dart';
import 'package:pin_dou/features/generate/generate_page.dart';

import 'package:pin_dou/features/common/candy/candy_button.dart';
import 'package:pin_dou/features/common/candy/candy_card.dart';
import '../helpers/app_harness.dart';
import '../helpers/images.dart';

void main() {
  late TestEnv env;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    Debouncer.instance.resetForTest();
    await t.tap(f);
    await settle(t);
  }

  ProviderContainer container(WidgetTester t) =>
      ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

  Draft draft(WidgetTester t) => container(t).read(draftProvider)!;

  Future<void> openSize(WidgetTester t, RgbaImage img, {Size? window}) async {
    if (window != null) {
      t.setWindowSize(window);
    } else {
      await t.binding.setSurfaceSize(const Size(800, 1400));
    }
    await t.pumpWidget(env.app());
    await settle(t);
    final c = container(t);
    final png = (await t.runAsync(() => encodePng(img)))!;
    // start() waits on the settings stream, which lives in the test's fake-async zone:
    // call it there and pump, rather than awaiting it inside runAsync.
    final started = c.read(draftProvider.notifier).start(source: img, sourcePng: png);
    await settle(t);
    await started;
    GoRouter.of(t.element(find.byType(Scaffold).first)).push('/create/size');
    await settle(t);
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  testWidgets('options are candy chips, stats sit on a candy card, next is a candy button', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    for (final label in ['104 钉', '按宽度', '完整放入']) {
      expect(find.ancestor(of: find.text(label), matching: find.byType(ChoiceChip)), findsOneWidget, reason: label);
    }
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(find.ancestor(of: find.textContaining('成品约'), matching: find.byType(CandyCard)), findsOneWidget);
    expect(find.widgetWithText(CandyButton, '下一步'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('shows grid size, finished size and bead estimate', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    expect(find.text('尺寸与构图'), findsOneWidget);
    expect(find.text('52 × 52 格'), findsOneWidget);
    expect(find.text('成品约 13.2 × 13.2 cm（含收缩）'), findsOneWidget);
    expect(find.text('预计 ~2,704 颗'), findsOneWidget);
    expect(find.text('照片建议 ≥ 104 格'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('the pattern size slider shrinks the picture and the bead estimate', (t) async {
    await openSize(t, solidImage(400, 400, 0xFF336699));
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('图案 52 × 52 格'), findsOneWidget);
    final slider = find.byKey(const Key('slider-zoom'));
    await t.ensureVisible(slider);
    await settle(t);
    // 20..300 across the track: tap a bit before the 1/10 mark for 45-50%.
    final box = t.getRect(slider);
    await t.tapAt(Offset(box.left + 24 + (box.width - 48) * (30 / 280), box.center.dy));
    await settle(t);
    final zoom = draft(t).composition.zoom;
    expect(zoom, inInclusiveRange(0.45, 0.55));
    final cells = (52 * zoom).round();
    expect(find.text('图案 $cells × $cells 格'), findsOneWidget);
    expect(find.text('${(zoom * 100).round()}%'), findsOneWidget);
    expect(find.text('预计 ~2,704 颗'), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('steppers change blocks and stop at the limit', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.byKey(const Key('cols-plus')));
    expect(find.text('104 × 52 格'), findsOneWidget);
    expect(find.text('照片建议 ≥ 104 格'), findsNothing);
    await tap(t, find.text('104 钉'));
    for (var i = 0; i < 4; i++) {
      await tap(t, find.byKey(const Key('cols-plus')));
    }
    expect(draft(t).cols, 3);
    expect(find.text('312 × 104 格'), findsOneWidget);
    expect(t.widget<IconButton>(find.byKey(const Key('cols-plus'))).onPressed, isNull);
    expect(t.widget<IconButton>(find.byKey(const Key('rows-minus'))).onPressed, isNull);
    await tearDownApp(t);
  });

  testWidgets('width mode computes blocks and clamps', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.text('按宽度'));
    await t.enterText(find.byKey(const Key('width-input')), '30');
    await tap(t, find.text('应用'));
    final expected = layoutForWidth(
        widthCm: 30, type: BoardType.pegs52, imageAspect: 4 / 3, pitchMm: 2.6, shrinkPct: 2.5);
    expect((draft(t).cols, draft(t).rows), (expected.cols, expected.rows));
    expect(find.text('${expected.gridWidth} × ${expected.gridHeight} 格'), findsOneWidget);

    await t.enterText(find.byKey(const Key('width-input')), '500');
    await tap(t, find.text('应用'));
    expect(find.text('已达上限 6×6 块'), findsOneWidget);
    expect(find.text('312 × 312 格'), findsOneWidget);

    for (final bad in ['0', '-2', 'abc']) {
      await t.enterText(find.byKey(const Key('width-input')), bad);
      await tap(t, find.text('应用'));
      expect(find.text('请输入大于 0 的宽度'), findsOneWidget, reason: bad);
      expect(find.text('312 × 312 格'), findsOneWidget, reason: bad);
    }
    await tearDownApp(t);
  });

  testWidgets('contain mode lowers the estimate and shows align options', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    expect(find.text('左上'), findsNothing);
    await tap(t, find.text('完整放入'));
    expect(find.text('居中'), findsOneWidget);
    expect(find.text('左上'), findsOneWidget);
    expect(draft(t).composition.fit, FitMode.contain);
    final n = estimateBeadCount(solidImage(400, 300, 0xFF336699), const Composition(fit: FitMode.contain), 52, 52);
    expect(find.text('预计 ~${formatThousands(n)} 颗'), findsOneWidget);
    await tap(t, find.text('左上'));
    expect(draft(t).composition.align, GridAlign.topLeft);
    await tearDownApp(t);
  });

  testWidgets('the estimate leaves out the removed background', (t) async {
    // Left half transparent: on the default 52 × 52 grid only the 26 right-hand columns hold beads.
    await openSize(t, leftClearImage(400, 400, 0xFF336699));
    expect(find.text('52 × 52 格'), findsOneWidget);
    expect(find.text('预计 ~${formatThousands(26 * 52)} 颗'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('dragging the preview pans the composition', (t) async {
    await openSize(t, solidImage(400, 200, 0xFF336699));
    expect((draft(t).cols, draft(t).rows), (2, 1));
    await tap(t, find.byKey(const Key('cols-minus'))); // 1×1 so the 2:1 image overflows sideways
    await t.drag(find.byKey(const Key('composition-preview')), const Offset(-40, 0));
    await settle(t);
    expect(draft(t).composition.offsetX, greaterThan(0));
    expect(draft(t).composition.offsetY, 0);
    await tearDownApp(t);
  });

  testWidgets('next goes to generate page', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.text('下一步'));
    expect(find.text('生成图纸'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('tapping 下一步 twice opens one generate page', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    Debouncer.instance.resetForTest();
    await t.tap(find.text('下一步'));
    await t.tap(find.text('下一步'), warnIfMissed: false);
    await settle(t);
    expect(find.byType(GeneratePage, skipOffstage: false), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('a huge width clamps to the limit', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.text('按宽度'));
    await t.enterText(find.byKey(const Key('width-input')), '1e308');
    await tap(t, find.text('应用'));
    expect(t.takeException(), isNull);
    expect((draft(t).cols, draft(t).rows), (6, 6));
    expect(find.text('已达上限 6×6 块'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('switching board in width mode re-applies the width', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.text('按宽度'));
    await t.enterText(find.byKey(const Key('width-input')), '500');
    await tap(t, find.text('应用'));
    expect(find.text('已达上限 6×6 块'), findsOneWidget);
    await tap(t, find.text('104 钉'));
    expect(find.text('已达上限 6×6 块'), findsNothing);
    expect(find.text('已达上限 3×3 块'), findsOneWidget);
    expect((draft(t).cols, draft(t).rows), (3, 3));
    await tearDownApp(t);
  });

  testWidgets('changing blocks by hand clears the limit note', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.text('按宽度'));
    await t.enterText(find.byKey(const Key('width-input')), '500');
    await tap(t, find.text('应用'));
    expect(find.text('已达上限 6×6 块'), findsOneWidget);
    await tap(t, find.text('按板数'));
    await tap(t, find.byKey(const Key('cols-minus')));
    expect(find.textContaining('已达上限'), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('applying a width puts the keyboard away', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.text('按宽度'));
    await t.enterText(find.byKey(const Key('width-input')), '30');
    expect(t.testTextInput.isVisible, isTrue);
    await tap(t, find.text('应用'));
    expect(t.testTextInput.isVisible, isFalse); // iOS decimal pads have no return key
    await tearDownApp(t);
  });

  testWidgets('tapping outside the width field puts the keyboard away', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.text('按宽度'));
    await t.enterText(find.byKey(const Key('width-input')), '30');
    await settle(t); // the field rebuilds as focused before the user taps elsewhere
    expect(t.testTextInput.isVisible, isTrue);
    await tap(t, find.text('52 × 52 格'));
    expect(t.testTextInput.isVisible, isFalse);
    await tearDownApp(t);
  });

  testWidgets('fits a small phone with the keyboard up', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await tap(t, find.text('按宽度'));
    await t.enterText(find.byKey(const Key('width-input')), '30');
    await t.binding.setSurfaceSize(const Size(360, 640));
    t.view.viewInsets = FakeViewPadding(bottom: 280 * t.view.devicePixelRatio);
    addTearDown(t.view.resetViewInsets);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('composition-preview')), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('back from size asks before dropping a new draft', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699));
    await t.tapBack();
    await settle(t);
    expect(find.text('放弃这个新作品？'), findsOneWidget);
    await tap(t, find.text('继续编辑'));
    expect(find.text('尺寸与构图'), findsOneWidget);
    await t.tapBack();
    await settle(t);
    await tap(t, find.text('放弃'));
    expect(find.text('尺寸与构图'), findsNothing);
    expect(container(t).read(draftProvider), isNull);
    await tearDownApp(t);
  });

  testWidgets('a wide window puts the controls in a panel right of the preview', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699), window: const Size(1280, 800));
    expect(find.byType(TwoPane), findsOneWidget);
    expect(t.getTopLeft(find.byKey(const Key('slider-zoom'))).dx, greaterThan(920));
    expect(t.getTopLeft(find.widgetWithText(CandyButton, '下一步')).dx, greaterThan(920));
    expect(t.getRect(find.byKey(const Key('composition-preview'))).right, lessThanOrEqualTo(920));
    // The preview uses the height the window has, not the phone's 300.
    expect(t.getSize(find.byKey(const Key('composition-preview'))).height, greaterThan(400));
    await tap(t, find.widgetWithText(CandyButton, '下一步'));
    expect(find.byKey(const Key('compare-view')), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('the mouse wheel over the preview zooms the pattern', (t) async {
    await openSize(t, solidImage(400, 300, 0xFF336699), window: const Size(1280, 800));
    expect(find.text('100%'), findsOneWidget);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await t.sendEventToBinding(mouse.hover(t.getCenter(find.byKey(const Key('composition-preview')))));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, 300)));
    await settle(t);
    expect(find.text('37%'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('the wheel is only mentioned on desktop', (t) async {
    env = TestEnv(caps: PlatformCaps.of(TargetPlatform.android));
    await openSize(t, solidImage(400, 300, 0xFF336699), window: const Size(1280, 800));
    expect(find.text('拖动选取保留区域，双指缩放'), findsOneWidget);
    await tearDownApp(t);
    env = TestEnv(caps: PlatformCaps.of(TargetPlatform.macOS));
    await openSize(t, solidImage(400, 300, 0xFF336699), window: const Size(1280, 800));
    expect(find.text('拖动选取保留区域，滚轮或双指缩放'), findsOneWidget);
    await tearDownApp(t);
  });
}
