import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/print_plan.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/data/settings_repository.dart';
import 'package:pin_dou/features/export/pattern_image.dart';
import 'package:pin_dou/platform/platform_caps.dart';

import 'package:pin_dou/features/common/candy/candy_group.dart';
import '../../helpers/app_harness.dart';
import '../../helpers/projects.dart';

void main() {
  late TestEnv env;
  final palette = Palette.fromJson(jsonDecode(File('assets/palettes/mard-221.json').readAsStringSync()));

  setUp(() {
    Debouncer.instance.resetForTest();
    env = TestEnv();
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await t.pump(const Duration(milliseconds: 200));
      await t.pumpAndSettle();
    }
  }

  bool shown(Finder f) => f.evaluate().isNotEmpty;

  /// Exports run on another isolate and on the GPU: give them real time.
  Future<void> settleUntil(WidgetTester t, bool Function() done) async {
    for (var i = 0; i < 400 && !done(); i++) {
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

  Future<void> openExport(WidgetTester t, int id) async {
    await t.binding.setSurfaceSize(const Size(800, 1700));
    await t.pumpWidget(env.app());
    await settle(t);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/projects/$id/export');
    await settleUntil(t, () => shown(find.byKey(const Key('export-print'))));
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  /// 52-peg boards; one A1 bead at the top-left of A1, nothing on the others.
  BeadGrid oneBead({int cols = 1}) => BeadGrid(52 * cols, 52, 'mard-221')..set(0, 0, 1);

  Future<int> seed(WidgetTester t, {int cols = 1, BoardType board = BoardType.pegs52, BeadGrid? grid}) async =>
      (await t.runAsync(() => seedProject(env, cols: cols, board: board, grid: grid ?? oneBead(cols: cols))))!;

  /// Starts an export and waits until [done] and the progress bar is gone;
  /// the bar never settles, so no pumpAndSettle while it runs.
  Future<void> export(WidgetTester t, String key, bool Function() done) async {
    Debouncer.instance.resetForTest();
    await t.tap(find.byKey(Key(key)));
    await settleUntil(t, () => done() && !shown(find.byType(LinearProgressIndicator)));
  }

  ListTile tile(WidgetTester t, String key) => t.widget<ListTile>(find.byKey(Key(key)));

  testWidgets('the actions sit in candy groups and the formats are chips', (t) async {
    final id = await seed(t);
    await openExport(t, id);
    expect(find.byType(CandyGroup), findsAtLeastNWidgets(3));
    expect(find.ancestor(of: find.byKey(const Key('export-print')), matching: find.byType(CandyGroup)), findsOneWidget);
    expect(t.widget(find.byKey(const Key('image-format-png'))), isA<ChoiceChip>());
    await tearDownApp(t);
  });

  testWidgets('sharing the PDF sends one PDF named after the project', (t) async {
    await openExport(t, await seed(t));
    await export(t, 'export-pdf', () => env.exports.shared.isNotEmpty);
    final file = env.exports.shared.single.single;
    expect(file.name, '测试作品-图纸.pdf');
    expect(file.mimeType, 'application/pdf');
    expect(latin1.decode(file.bytes.sublist(0, 4)), '%PDF');
    await tearDownApp(t);
  });

  testWidgets('print sends the PDF to the printer', (t) async {
    await openExport(t, await seed(t));
    await export(t, 'export-print', () => env.exports.printed.isNotEmpty);
    final job = env.exports.printed.single;
    expect(job.pdf.name, '测试作品-图纸.pdf');
    expect(job.paper, Paper.a4);
    expect(env.exports.shared, isEmpty);
    await tearDownApp(t);
  });

  testWidgets('the page count follows the paper', (t) async {
    await openExport(t, await seed(t, board: BoardType.pegs104, grid: BeadGrid(104, 104, 'mard-221')..set(0, 0, 1)));
    expect(find.textContaining('4 页图纸'), findsOneWidget);
    await tap(t, find.byKey(const Key('paper-a3')));
    expect(find.textContaining('1 页图纸'), findsOneWidget);
    await export(t, 'export-print', () => env.exports.printed.isNotEmpty);
    expect(env.exports.printed.single.paper, Paper.a3);
    await tearDownApp(t);
  });

  Future<void> pickJpg(WidgetTester t) => tap(t, find.byKey(const Key('image-format-jpg')));

  testWidgets('board PNGs are one per non-empty board', (t) async {
    await openExport(t, await seed(t, cols: 2));
    await export(t, 'export-board-images', () => env.exports.shared.isNotEmpty);
    expect([for (final f in env.exports.shared.single) f.name], ['测试作品-A1.png']);
    expect(env.exports.shared.single.single.mimeType, 'image/png');
    await tearDownApp(t);
  });

  testWidgets('the whole pattern is shared as one PNG by default', (t) async {
    await openExport(t, await seed(t, cols: 2));
    await export(t, 'export-image', () => env.exports.shared.isNotEmpty);
    final file = env.exports.shared.single.single;
    expect(file.name, '测试作品-全图.png');
    expect(file.mimeType, 'image/png');
    expect(ascii.decode(file.bytes.sublist(1, 4)), 'PNG');
    await tearDownApp(t);
  });

  group('whole-image numbering', () {
    // Two 52-peg boards, 104×52, drawn at 40 px a cell under a 48 px title.
    // Column 53's slot: the test font draws glyphs as solid boxes, so "1"
    // (18 px, from x+11) leaves x+9 bare while "53" (2×12 px, from x+8) covers it.
    Future<int> slot53Pixel(WidgetTester t) async {
      await openExport(t, await seed(t, cols: 2));
      await export(t, 'export-image', () => env.exports.shared.isNotEmpty);
      final bytes = env.exports.shared.single.single.bytes;
      return (await t.runAsync(() async {
        final image = await decodeImageFromList(bytes);
        final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        final i = ((48 + 20) * image.width + 40 + 52 * 40 + 9) * 4;
        image.dispose();
        return data.getUint8(i + 3) << 24 | data.getUint8(i) << 16 | data.getUint8(i + 1) << 8 | data.getUint8(i + 2);
      }))!;
    }

    testWidgets('restarts from 1 on each board by default', (t) async {
      expect(await slot53Pixel(t), rulerArgb);
      await tearDownApp(t);
    });

    testWidgets('runs on when the setting says so', (t) async {
      await t.runAsync(() => SettingsRepository(env.db)
          .save(AppSettings.defaults.copyWith(rulerNumbering: RulerNumbering.continuous)));
      expect(await slot53Pixel(t), isNot(rulerArgb));
      await tearDownApp(t);
    });
  });

  testWidgets('with JPG picked the whole pattern is shared as one JPG', (t) async {
    await openExport(t, await seed(t, cols: 2));
    await pickJpg(t);
    await export(t, 'export-image', () => env.exports.shared.isNotEmpty);
    final file = env.exports.shared.single.single;
    expect(file.name, '测试作品-全图.jpg');
    expect(file.mimeType, 'image/jpeg');
    expect(file.bytes.sublist(0, 2), [0xFF, 0xD8]);
    await tearDownApp(t);
  });

  testWidgets('board JPGs are one per non-empty board', (t) async {
    await openExport(t, await seed(t, cols: 2));
    await pickJpg(t);
    await export(t, 'export-board-images', () => env.exports.shared.isNotEmpty);
    expect([for (final f in env.exports.shared.single) f.name], ['测试作品-A1.jpg']);
    expect(env.exports.shared.single.single.mimeType, 'image/jpeg');
    await tearDownApp(t);
  });

  testWidgets('the whole pattern is saved to the photo library in the picked format', (t) async {
    await openExport(t, await seed(t, cols: 2));
    await export(t, 'save-image', () => env.exports.saved.isNotEmpty);
    expect(env.exports.saved.single.single.name, '测试作品-全图.png');
    expect(find.text('已保存到相册'), findsOneWidget);
    await pickJpg(t);
    await export(t, 'save-image', () => env.exports.saved.length == 2);
    expect(env.exports.saved.last.single.mimeType, 'image/jpeg');
    expect(env.exports.shared, isEmpty);
    await tearDownApp(t);
  });

  testWidgets('board images are saved to the photo library, one per non-empty board', (t) async {
    await openExport(t, await seed(t, cols: 2));
    await export(t, 'save-board-images', () => env.exports.saved.isNotEmpty);
    expect([for (final f in env.exports.saved.single) f.name], ['测试作品-A1.png']);
    expect(find.text('已保存 1 张图到相册'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('the mirror switch flips what is exported', (t) async {
    await openExport(t, await seed(t));
    await tap(t, find.byKey(const Key('export-mirror')));
    await export(t, 'export-board-images', () => env.exports.shared.isNotEmpty);
    final png = env.exports.shared.single.single.bytes;
    // 32 px cells, a one-cell margin and the 48 px title bar: the bead at
    // column 0 is drawn in column 51.
    final (left, right) = (await t.runAsync(() async {
      final image = await decodeImageFromList(Uint8List.fromList(png));
      final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      int at(int x, int y) {
        final i = (y * image.width + x) * 4;
        return data.getUint8(i + 3) << 24 | data.getUint8(i) << 16 | data.getUint8(i + 1) << 8 | data.getUint8(i + 2);
      }

      final pixels = (at(32 + 4, 48 + 32 + 4), at(52 * 32 + 4, 48 + 32 + 4));
      image.dispose();
      return pixels;
    }))!;
    expect(right, palette.colors[0].argb);
    expect(left, isNot(palette.colors[0].argb));
    await tearDownApp(t);
  });

  testWidgets('copying the usage list puts it on the clipboard', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await openExport(t, await seed(t));
    await tap(t, find.byKey(const Key('export-copy-usage')));
    expect(copied, startsWith('测试作品\n'));
    expect(copied, endsWith('\nA1 ×1'));
    expect(find.text('已复制用量清单'), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('sharing the usage list sends it as text', (t) async {
    await openExport(t, await seed(t));
    await export(t, 'export-share-usage', () => env.exports.texts.isNotEmpty);
    expect(env.exports.texts.single, startsWith('测试作品\n'));
    await tearDownApp(t);
  });

  testWidgets('shares are anchored on the row that was tapped', (t) async {
    await openExport(t, await seed(t));
    await export(t, 'export-image', () => env.exports.shared.isNotEmpty);
    await export(t, 'export-share-usage', () => env.exports.texts.isNotEmpty);
    expect(env.exports.origins, [
      t.getRect(find.byKey(const Key('export-image'))),
      t.getRect(find.byKey(const Key('export-share-usage'))),
    ]);
    await tearDownApp(t);
  });

  testWidgets('an empty pattern cannot be exported', (t) async {
    await openExport(t, await seed(t, grid: BeadGrid(52, 52, 'mard-221')));
    for (final key in ['export-print', 'export-pdf', 'export-image', 'save-image', 'export-board-images', 'save-board-images']) {
      expect(tile(t, key).enabled, isFalse, reason: key);
    }
    expect(find.text('图纸是空的，没有可导出的内容'), findsOneWidget);
    expect(tile(t, 'export-copy-usage').enabled, isTrue);
    expect(tile(t, 'export-share-usage').enabled, isTrue);
    await tearDownApp(t);
  });

  testWidgets('a failed export says so and can be retried', (t) async {
    env.exports.error = Exception('no printer');
    await openExport(t, await seed(t));
    await export(t, 'export-print', () => shown(find.textContaining('导出失败')));
    expect(find.textContaining('导出失败'), findsOneWidget);
    expect(tile(t, 'export-print').enabled, isTrue);
    await tearDownApp(t);
  });

  testWidgets('a failed save shows the platform reason, not the exception dump', (t) async {
    env.exports.error = PlatformException(code: 'permission_denied', message: '没有相册权限，无法保存');
    await openExport(t, await seed(t));
    await export(t, 'save-image', () => shown(find.textContaining('导出失败')));
    expect(find.text('导出失败：没有相册权限，无法保存'), findsOneWidget);
    await tearDownApp(t);
  });

  group('desktop', () {
    const shares = ['export-pdf', 'export-image', 'export-board-images', 'export-share-usage'];

    testWidgets('Windows has no share sheet: nothing offers to share', (t) async {
      env = TestEnv(caps: PlatformCaps.of(TargetPlatform.windows));
      await openExport(t, await seed(t));
      for (final key in shares) {
        expect(find.byKey(Key(key)), findsNothing, reason: key);
      }
      expect(find.byKey(const Key('export-copy-usage')), findsOneWidget);
      await tearDownApp(t);
    });

    testWidgets('macOS keeps sharing next to saving to files', (t) async {
      env = TestEnv(caps: PlatformCaps.of(TargetPlatform.macOS));
      await openExport(t, await seed(t));
      for (final key in shares) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: key);
      }
      expect(find.text('保存整张图到文件…'), findsOneWidget);
      await tearDownApp(t);
    });

    testWidgets('the whole pattern is saved to a file, not the photo library', (t) async {
      env = TestEnv(caps: PlatformCaps.of(TargetPlatform.windows));
      env.exports.saveLocation = r'C:\图纸\测试作品-全图.png';
      await openExport(t, await seed(t));
      expect(find.text('保存整张图到文件…'), findsOneWidget);
      await export(t, 'save-image', () => env.exports.filed.isNotEmpty);
      expect(env.exports.filed.single.single.name, '测试作品-全图.png');
      expect(env.exports.saved, isEmpty);
      expect(find.text(r'已保存到 C:\图纸\测试作品-全图.png'), findsOneWidget);
      await tearDownApp(t);
    });

    testWidgets('board images go into one folder', (t) async {
      env = TestEnv(caps: PlatformCaps.of(TargetPlatform.linux));
      env.exports.saveLocation = '/home/me/图纸';
      await openExport(t, await seed(t, cols: 2));
      expect(find.text('保存每块板到文件夹…'), findsOneWidget);
      await export(t, 'save-board-images', () => env.exports.filed.isNotEmpty);
      expect([for (final f in env.exports.filed.single) f.name], ['测试作品-A1.png']);
      expect(find.text('已保存 1 张图到 /home/me/图纸'), findsOneWidget);
      await tearDownApp(t);
    });

    testWidgets('the PDF can be saved to a file', (t) async {
      env = TestEnv(caps: PlatformCaps.of(TargetPlatform.windows));
      await openExport(t, await seed(t));
      await export(t, 'save-pdf', () => env.exports.filed.isNotEmpty);
      expect(env.exports.filed.single.single.name, '测试作品-图纸.pdf');
      await tearDownApp(t);
    });

    testWidgets('phones have no save-PDF row', (t) async {
      await openExport(t, await seed(t));
      expect(find.byKey(const Key('save-pdf')), findsNothing);
      await tearDownApp(t);
    });

    testWidgets('cancelling the save dialog says nothing', (t) async {
      env = TestEnv(caps: PlatformCaps.of(TargetPlatform.windows));
      env.exports.saveLocation = null;
      await openExport(t, await seed(t));
      await export(t, 'save-image', () => env.exports.filed.isNotEmpty);
      expect(find.textContaining('已保存'), findsNothing);
      await tearDownApp(t);
    });
  });
}
