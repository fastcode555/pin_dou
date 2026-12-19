import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/features/common/candy/candy_dialog.dart';
import 'package:pin_dou/core/imaging/raster.dart';
import 'package:pin_dou/features/common/image_codec.dart';
import 'package:pin_dou/features/create/draft.dart';

import 'package:pin_dou/features/common/candy/candy_button.dart';
import '../helpers/app_harness.dart';
import '../helpers/images.dart';

const white = 0xFFFFFFFF, red = 0xFFD02020;

/// [w]×[h] image from a color function (ARGB).
RgbaImage picture(int w, int h, int Function(int x, int y) argbAt) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = argbAt(x, y), i = (y * w + x) * 4;
      px[i] = (c >> 16) & 0xFF;
      px[i + 1] = (c >> 8) & 0xFF;
      px[i + 2] = c & 0xFF;
      px[i + 3] = (c >> 24) & 0xFF;
    }
  }
  return RgbaImage(w, h, px);
}

/// 40×40 white with a 16×16 red square at (12, 12); [hole] leaves a 4×4 white hole in its middle.
RgbaImage redSquare({bool hole = false}) => picture(40, 40, (x, y) {
      final inSquare = x >= 12 && x < 28 && y >= 12 && y < 28;
      final inHole = hole && x >= 18 && x < 22 && y >= 18 && y < 22;
      return inSquare && !inHole ? red : white;
    });

int alphaAt(RgbaImage img, int x, int y) => img.pixels[(y * img.width + x) * 4 + 3];

void main() {
  late TestEnv env;

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
  });

  bool shown(Finder f) => f.evaluate().isNotEmpty;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pumpAndSettle();
    }
  }

  /// Pumps with real time in between (isolates, image codecs) until nothing is busy and [until] holds.
  Future<void> waitIdle(WidgetTester t, {bool Function()? until}) async {
    for (var i = 0; i < 150; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 16));
      if (!shown(find.byType(LinearProgressIndicator)) && (until?.call() ?? true)) break;
    }
    await t.pumpAndSettle();
  }

  Future<void> press(WidgetTester t, String key, {bool Function()? until}) async {
    Debouncer.instance.resetForTest();
    await t.tap(find.byKey(Key(key)));
    await waitIdle(t, until: until);
  }

  Future<void> next(WidgetTester t) => press(t, 'bg-next', until: () => shown(find.text('尺寸与构图')));

  Future<void> back(WidgetTester t) async {
    Debouncer.instance.resetForTest();
    await t.tapBack();
    await settle(t);
  }

  ProviderContainer container(WidgetTester t) => ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

  Draft? draft(WidgetTester t) => container(t).read(draftProvider);

  Future<void> openBackground(WidgetTester t, RgbaImage img) async {
    await t.binding.setSurfaceSize(const Size(800, 1400));
    await t.pumpWidget(env.app());
    await settle(t);
    final c = container(t);
    final png = (await t.runAsync(() => encodePng(img)))!;
    // start() waits on the settings stream, which lives in the test's fake-async zone.
    final started = c.read(draftProvider.notifier).start(source: img, sourcePng: png);
    await settle(t);
    await started;
    GoRouter.of(t.element(find.byType(Scaffold).first)).push('/create/background');
    await waitIdle(t);
    expect(find.byKey(const Key('page-background')), findsOneWidget);
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  testWidgets('next is a candy button and the tools are choice chips', (t) async {
    await openBackground(t, solidImage(40, 30, 0xFF3366CC));
    expect(t.widget(find.byKey(const Key('bg-next'))), isA<CandyButton>());
    expect(t.widget(find.byKey(const Key('tool-wand'))), isA<ChoiceChip>());
    await tearDownApp(t);
  });

  testWidgets('skip keeps the image and goes on to size', (t) async {
    final img = redSquare();
    await openBackground(t, img);
    await press(t, 'bg-skip', until: () => shown(find.text('尺寸与构图')));
    expect(find.text('尺寸与构图'), findsOneWidget);
    expect(draft(t)!.source.pixels, img.pixels);
    await tearDownApp(t);
  });

  testWidgets('solid background removal makes the border transparent', (t) async {
    await openBackground(t, redSquare());
    await press(t, 'bg-solid');
    await next(t);
    expect(find.text('尺寸与构图'), findsOneWidget);
    final d = draft(t)!;
    expect(alphaAt(d.source, 0, 0), 0);
    expect(alphaAt(d.source, 20, 20), 255);
    // What gets saved (source.png) carries the same transparency.
    final saved = (await t.runAsync(() => decodeForProcessing(d.sourcePng)))!;
    expect(alphaAt(saved, 0, 0), 0);
    expect(alphaAt(saved, 20, 20), 255);
    await tearDownApp(t);
  });

  testWidgets('the default tolerance keeps a light subject on white', (t) async {
    // Light skin (255, 224, 196) without an outline, touching nothing but the white background.
    await openBackground(t, picture(40, 40, (x, y) => x >= 12 && x < 28 && y >= 12 && y < 28 ? 0xFFFFE0C4 : 0xFFFFFFFF));
    await press(t, 'bg-solid');
    await next(t);
    expect(find.text('尺寸与构图'), findsOneWidget, reason: 'the subject must not go with the background');
    final s = draft(t)!.source;
    expect(alphaAt(s, 0, 0), 0);
    expect(alphaAt(s, 12, 12), 255, reason: 'the subject where it meets the background');
    expect(alphaAt(s, 20, 20), 255);
    await tearDownApp(t);
  });

  testWidgets('the wand removes the region that is tapped', (t) async {
    await openBackground(t, redSquare(hole: true));
    await press(t, 'tool-wand');
    final image = t.getRect(find.byKey(const Key('bg-image')));
    await t.tapAt(image.topLeft + const Offset(3, 3));
    await waitIdle(t);
    await next(t);
    final s = draft(t)!.source;
    expect(alphaAt(s, 0, 0), 0);
    expect(alphaAt(s, 39, 39), 0);
    expect(alphaAt(s, 20, 20), 255, reason: 'the hole is not joined to the white that was tapped');
    expect(alphaAt(s, 14, 14), 255);
    await tearDownApp(t);
  });

  testWidgets('erasing with the brush clears what it covers', (t) async {
    await openBackground(t, redSquare());
    await press(t, 'tool-erase');
    final image = t.getRect(find.byKey(const Key('bg-image')));
    await t.dragFrom(image.center - const Offset(30, 0), const Offset(60, 0));
    await waitIdle(t);
    await next(t);
    final s = draft(t)!.source;
    expect(alphaAt(s, 20, 20), 0);
    expect(alphaAt(s, 20, 12), 255);
    expect(alphaAt(s, 0, 0), 255);
    await tearDownApp(t);
  });

  /// Two fingers on the picture spreading apart: the second moves right, the first moves left by [firstStep]
  /// per step (0: it stays put, a one-sided pinch), after moving [lead] on its own before the second lands.
  Future<void> pinchOut(WidgetTester t, {double lead = 0, double firstStep = 20}) async {
    final c = t.getRect(find.byKey(const Key('bg-image'))).center;
    final a = await t.startGesture(c - const Offset(40, 0));
    if (lead > 0) await a.moveBy(Offset(-lead, 0));
    await t.pump();
    final b = await t.startGesture(c + const Offset(40, 0));
    await t.pump();
    for (var i = 0; i < 6; i++) {
      if (firstStep > 0) await a.moveBy(Offset(-firstStep, 0));
      await b.moveBy(const Offset(30, 0));
      await t.pump();
    }
    await a.up();
    await b.up();
    await waitIdle(t);
  }

  double zoom(WidgetTester t) => t
      .widget<InteractiveViewer>(find.byKey(const Key('bg-canvas')))
      .transformationController!
      .value
      .getMaxScaleOnAxis();

  bool canUndo(WidgetTester t) => t.widget<ButtonStyleButton>(find.byKey(const Key('bg-undo'))).onPressed != null;

  bool allKept(RgbaImage s) => [for (var i = 3; i < s.pixels.length; i += 4) s.pixels[i]].every((a) => a == 255);

  testWidgets('pinching while erasing zooms and erases nothing', (t) async {
    await openBackground(t, redSquare());
    await press(t, 'tool-erase');
    await pinchOut(t, lead: 10);
    expect(zoom(t), greaterThan(1.5));
    expect(canUndo(t), isFalse);
    await next(t);
    expect(allKept(draft(t)!.source), isTrue);
    await tearDownApp(t);
  });

  testWidgets('pinching with the wand zooms and removes nothing', (t) async {
    await openBackground(t, redSquare());
    await press(t, 'tool-wand');
    await pinchOut(t, firstStep: 0);
    expect(zoom(t), greaterThan(1.5));
    expect(canUndo(t), isFalse);
    await next(t);
    expect(allKept(draft(t)!.source), isTrue);
    await tearDownApp(t);
  });

  testWidgets('the restore brush brings back what was removed', (t) async {
    await openBackground(t, redSquare());
    await press(t, 'bg-solid');
    await press(t, 'tool-restore');
    final image = t.getRect(find.byKey(const Key('bg-image')));
    await t.dragFrom(image.topLeft + const Offset(10, 10), const Offset(100, 0));
    await waitIdle(t);
    await next(t);
    final s = draft(t)!.source;
    expect(alphaAt(s, 2, 0), 255);
    expect(alphaAt(s, 0, 39), 0);
    expect(alphaAt(s, 20, 20), 255);
    await tearDownApp(t);
  });

  testWidgets('auto uses the segmenter', (t) async {
    env.segmenter.mask = (img) => Uint8List.fromList([
          for (var y = 0; y < img.height; y++)
            for (var x = 0; x < img.width; x++) x < img.width ~/ 2 ? 0 : 255,
        ]);
    await openBackground(t, redSquare());
    await press(t, 'bg-auto');
    await next(t);
    final s = draft(t)!.source;
    expect(alphaAt(s, 5, 20), 0);
    expect(alphaAt(s, 30, 20), 255);
    await tearDownApp(t);
  });

  testWidgets('auto is disabled when the device cannot do it', (t) async {
    env.segmenter.isAvailable = false;
    await openBackground(t, redSquare());
    expect(t.widget<ButtonStyleButton>(find.byKey(const Key('bg-auto'))).enabled, isFalse);
    expect(find.text('这台设备不支持自动抠图，可以用去纯色背景和橡皮'), findsOneWidget);
    expect(t.widget<ButtonStyleButton>(find.byKey(const Key('bg-solid'))).enabled, isTrue);
    await tearDownApp(t);
  });

  testWidgets('a failing segmenter says so', (t) async {
    env.segmenter.error = PlatformException(code: 'segment_failed');
    await openBackground(t, redSquare());
    await press(t, 'bg-auto', until: () => shown(find.byType(SnackBar)));
    expect(find.text('自动抠图失败，可以用去纯色背景和橡皮'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('an auto result without a subject leaves the mask alone', (t) async {
    env.segmenter.mask = (img) => Uint8List(img.width * img.height);
    await openBackground(t, redSquare());
    await press(t, 'bg-auto', until: () => shown(find.byType(SnackBar)));
    expect(find.text('没找到明显的主体，可以试试去纯色背景'), findsOneWidget);
    await next(t);
    expect(alphaAt(draft(t)!.source, 0, 0), 255);
    await tearDownApp(t);
  });

  testWidgets('undo brings back the previous mask', (t) async {
    await openBackground(t, redSquare());
    await press(t, 'bg-solid');
    await press(t, 'bg-undo');
    await next(t);
    expect(alphaAt(draft(t)!.source, 0, 0), 255);
    await tearDownApp(t);
  });

  testWidgets('everything erased cannot go on', (t) async {
    await openBackground(t, solidImage(40, 40, white));
    await press(t, 'bg-solid');
    await press(t, 'bg-next', until: () => shown(find.text('几乎全擦掉了，至少留下一部分')));
    expect(find.text('几乎全擦掉了，至少留下一部分'), findsOneWidget);
    expect(find.byKey(const Key('page-background')), findsOneWidget);
    expect(find.text('尺寸与构图'), findsNothing);
    await tearDownApp(t);
  });

  testWidgets('going back keeps the edits', (t) async {
    await openBackground(t, redSquare());
    await press(t, 'bg-solid');
    await next(t);
    await back(t);
    expect(find.byKey(const Key('page-background')), findsOneWidget);
    await next(t);
    expect(alphaAt(draft(t)!.source, 0, 0), 0);
    await tearDownApp(t);
  });

  testWidgets('undo after coming back restores the original image', (t) async {
    final img = redSquare();
    await openBackground(t, img);
    await press(t, 'bg-solid');
    await next(t);
    await back(t);
    await press(t, 'bg-undo');
    await next(t);
    expect(draft(t)!.source.pixels, img.pixels);
    await tearDownApp(t);
  });

  testWidgets('skipping after going on drops the removal', (t) async {
    final img = redSquare();
    await openBackground(t, img);
    await press(t, 'bg-solid');
    await next(t);
    await back(t);
    await press(t, 'bg-skip', until: () => shown(find.text('尺寸与构图')));
    expect(draft(t)!.source.pixels, img.pixels);
    await tearDownApp(t);
  });

  testWidgets('back from size returns here without asking', (t) async {
    await openBackground(t, redSquare());
    await press(t, 'bg-skip', until: () => shown(find.text('尺寸与构图')));
    await back(t);
    expect(find.byType(CandyDialog), findsNothing);
    expect(find.byKey(const Key('page-background')), findsOneWidget);
    expect(draft(t), isNotNull);
    await tearDownApp(t);
  });

  testWidgets('leaving asks before dropping the draft', (t) async {
    await openBackground(t, redSquare());
    await back(t);
    expect(find.text('放弃这个新作品？'), findsOneWidget);
    Debouncer.instance.resetForTest();
    await t.tap(find.text('放弃'));
    await settle(t);
    expect(find.byKey(const Key('page-background')), findsNothing);
    expect(draft(t), isNull);
    await tearDownApp(t);
  });
}
