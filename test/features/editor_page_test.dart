import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart' show Debouncer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_dou/features/common/adaptive.dart';
import 'package:pin_dou/features/pattern/pattern_viewport.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/data/project_store.dart';

import 'package:pin_dou/features/common/candy/bead_art.dart';
import 'package:pin_dou/features/common/candy/candy_card.dart';

import '../helpers/app_harness.dart';
import '../helpers/projects.dart';
import '../helpers/viewport.dart';

/// Cell values in mard-221: palette index + 1.
const a1 = 1, h7 = 190, b5 = 31;

void main() {
  late TestEnv env;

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

  Future<void> settleUntil(WidgetTester t, bool Function() done) async {
    for (var i = 0; i < 80 && !done(); i++) {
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

  bool shown(Finder f) => f.evaluate().isNotEmpty;

  ProjectStore store() => ProjectStore(env.db, env.root);

  /// 52×52 of A1 with the top-left 2×2 in H7.
  BeadGrid seeded() {
    final g = BeadGrid(52, 52, 'mard-221')..cells.fillRange(0, 52 * 52, a1);
    for (final (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
      g.set(x, y, h7);
    }
    return g;
  }

  Future<int> seed(WidgetTester t) async => (await t.runAsync(() => seedProject(env, grid: seeded())))!;

  Future<void> openEditor(WidgetTester t, int id) async {
    await t.binding.setSurfaceSize(const Size(800, 1700));
    await t.pumpWidget(env.app());
    await settle(t);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/projects/$id/edit');
    await settleUntil(t, () => shown(find.byKey(const Key('tool-brush'))));
  }

  Future<void> tearDownApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(env.dispose);
    await t.binding.setSurfaceSize(null);
  }

  Offset cell(WidgetTester t, int x, int y) => cellCenter(t, x, y, columns: 52, rows: 52);

  Future<void> stroke(WidgetTester t, (int, int) from, (int, int) to) async {
    final g = await t.startGesture(cell(t, from.$1, from.$2));
    await g.moveTo(cell(t, to.$1, to.$2));
    await g.up();
    await settle(t);
  }

  Future<void> tapCell(WidgetTester t, int x, int y) async {
    await t.tapAt(cell(t, x, y));
    await settle(t);
  }

  Future<void> pickSwatch(WidgetTester t, String code) async {
    final swatch = find.byKey(Key('swatch-$code')).first;
    await t.ensureVisible(swatch);
    await t.pumpAndSettle();
    await tap(t, swatch);
  }

  Future<void> pickColor(WidgetTester t, String code) async {
    await tap(t, find.byKey(const Key('current-color')));
    await pickSwatch(t, code);
  }

  Future<void> save(WidgetTester t) async {
    await tap(t, find.byKey(const Key('save-edits')));
    await settleUntil(t, () => shown(find.text('已保存')));
  }

  Future<BeadGrid> savedGrid(WidgetTester t, int id) async => (await t.runAsync(() => store().loadGrid(id)))!;

  bool canSave(WidgetTester t) => t.widget<TextButton>(find.byKey(const Key('save-edits'))).onPressed != null;

  bool enabled(WidgetTester t, String key) => t.widget<IconButton>(find.byKey(Key(key))).onPressed != null;

  bool selected(WidgetTester t, String tool) => t.widget<ChoiceChip>(find.byKey(Key('tool-$tool'))).selected;

  Finder current(String code) =>
      find.descendant(of: find.byKey(const Key('current-color')), matching: find.text(code));

  testWidgets('starts in move mode with the most used color', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    expect(selected(t, 'move'), isTrue);
    expect(current('A1'), findsOneWidget);
    expect(canSave(t), isFalse);
    expect(enabled(t, 'undo'), isFalse);
    expect(enabled(t, 'redo'), isFalse);
    await stroke(t, (10, 10), (14, 10)); // pans
    expect(canSave(t), isFalse);
    await tearDownApp(t);
  });

  testWidgets('the tools sit on a candy card and the current color is a bead', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    expect(find.ancestor(of: find.byKey(const Key('tool-brush')), matching: find.byType(CandyCard)), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('current-color')), matching: find.byType(BeadDot)), findsOneWidget);
    await tearDownApp(t);
  });

  testWidgets('brush paints the cells a stroke passes over', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await tap(t, find.byKey(const Key('tool-brush')));
    await pickColor(t, 'H7');
    expect(current('H7'), findsOneWidget);
    await stroke(t, (10, 10), (14, 10));
    expect(canSave(t), isTrue);
    await save(t);
    final g = await savedGrid(t, id);
    for (var x = 10; x <= 14; x++) {
      expect(g.at(x, 10), h7, reason: 'x=$x');
    }
    expect(g.at(9, 10), a1);
    expect(g.at(15, 10), a1);
    expect(g.at(12, 11), a1);
    await tearDownApp(t);
  });

  testWidgets('eraser empties the cells a stroke passes over', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await tap(t, find.byKey(const Key('tool-eraser')));
    await stroke(t, (3, 3), (3, 6));
    await save(t);
    final g = await savedGrid(t, id);
    for (var y = 3; y <= 6; y++) {
      expect(g.at(3, y), 0, reason: 'y=$y');
    }
    expect(g.at(3, 7), a1);
    await tearDownApp(t);
  });

  testWidgets('undo and redo restore the grid', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await tap(t, find.byKey(const Key('tool-brush')));
    await pickColor(t, 'H7');
    await stroke(t, (10, 10), (12, 10));
    await stroke(t, (10, 20), (12, 20));
    await tap(t, find.byKey(const Key('undo')));
    expect(enabled(t, 'redo'), isTrue);
    await save(t);
    var g = await savedGrid(t, id);
    expect([for (var x = 10; x <= 12; x++) g.at(x, 10)], [h7, h7, h7]);
    expect([for (var x = 10; x <= 12; x++) g.at(x, 20)], [a1, a1, a1]);
    await tap(t, find.byKey(const Key('redo')));
    expect(enabled(t, 'redo'), isFalse);
    await save(t);
    g = await savedGrid(t, id);
    expect([for (var x = 10; x <= 12; x++) g.at(x, 20)], [h7, h7, h7]);
    await tearDownApp(t);
  });

  testWidgets('undo back to the saved state is not a change', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await tap(t, find.byKey(const Key('tool-brush')));
    await pickColor(t, 'H7');
    await stroke(t, (10, 10), (12, 10));
    expect(canSave(t), isTrue);
    await tap(t, find.byKey(const Key('undo')));
    expect(canSave(t), isFalse);
    await tap(t, find.byKey(const Key('redo')));
    expect(canSave(t), isTrue);
    await save(t);
    expect(canSave(t), isFalse);
    await tap(t, find.byKey(const Key('undo')));
    expect(canSave(t), isTrue);
    await tearDownApp(t);
  });

  testWidgets('undo with a second finger mid-stroke ends that stroke first', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await tap(t, find.byKey(const Key('tool-brush')));
    await pickColor(t, 'B5');
    await stroke(t, (10, 10), (12, 10));
    await pickColor(t, 'H7');
    final g = await t.startGesture(cell(t, 10, 10));
    await g.moveTo(cell(t, 11, 10));
    await t.pump();
    await tap(t, find.byKey(const Key('undo')));
    await g.moveTo(cell(t, 12, 10));
    await g.up();
    await settle(t);
    await save(t);
    final saved = await savedGrid(t, id);
    expect([for (var x = 10; x <= 13; x++) saved.at(x, 10)], [b5, b5, b5, a1]);
    await tearDownApp(t);
  });

  testWidgets('eyedropper picks the color of the tapped bead', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    expect(current('A1'), findsOneWidget);
    await tap(t, find.byKey(const Key('tool-picker')));
    await tapCell(t, 0, 0);
    expect(current('H7'), findsOneWidget);
    expect(selected(t, 'brush'), isTrue);
    expect(canSave(t), isFalse);
    await tearDownApp(t);
  });

  testWidgets('fill recolors only the touching region', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await pickColor(t, 'B5');
    await tap(t, find.byKey(const Key('tool-fill')));
    await tapCell(t, 0, 0);
    await save(t);
    final g = await savedGrid(t, id);
    for (final (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
      expect(g.at(x, y), b5, reason: '($x,$y)');
    }
    expect(g.at(2, 0), a1);
    expect(g.at(0, 2), a1);
    expect(g.at(30, 30), a1);
    await tearDownApp(t);
  });

  testWidgets('replace color changes every bead of that color', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await tap(t, find.byKey(const Key('replace-color')));
    expect(find.text('把哪个颜色换掉？'), findsOneWidget);
    await tap(t, find.byKey(const Key('replace-from-A1')));
    expect(find.text('换成…'), findsOneWidget);
    await pickSwatch(t, 'B5');
    await save(t);
    final g = await savedGrid(t, id);
    expect(g.cells.where((v) => v == a1), isEmpty);
    expect(g.cells.where((v) => v == b5).length, 52 * 52 - 4);
    expect(g.at(0, 0), h7);
    await tearDownApp(t);
  });

  testWidgets('saving stores the edits and marks the project as edited', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await tap(t, find.byKey(const Key('tool-brush')));
    await pickColor(t, 'H7');
    await stroke(t, (20, 20), (21, 20));
    await save(t);
    expect(find.text('已保存'), findsOneWidget);
    expect(canSave(t), isFalse);
    final info = (await t.runAsync(() => store().watchInfo(id).first))!;
    expect(info.hasManualEdits, isTrue);
    await tearDownApp(t);
  });

  testWidgets('leaving with unsaved edits asks first', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await tap(t, find.byKey(const Key('tool-brush')));
    await pickColor(t, 'H7');
    await stroke(t, (20, 20), (21, 20));
    await t.tapBack();
    await settle(t);
    expect(find.text('放弃这次修改？'), findsOneWidget);
    await tap(t, find.text('继续编辑'));
    expect(shown(find.byKey(const Key('tool-brush'))), isTrue);
    await t.tapBack();
    await settle(t);
    await tap(t, find.text('放弃'));
    expect(shown(find.byKey(const Key('tool-brush'))), isFalse);
    expect(shown(find.byKey(const Key('edit-pattern'))), isTrue);
    expect((await savedGrid(t, id)).at(20, 20), a1);
    await tearDownApp(t);
  });

  testWidgets('leaving without edits does not ask', (t) async {
    final id = await seed(t);
    await openEditor(t, id);
    await t.tapBack();
    await settle(t);
    expect(find.text('放弃这次修改？'), findsNothing);
    expect(shown(find.byKey(const Key('edit-pattern'))), isTrue);
    await tearDownApp(t);
  });

  group('wide window', () {
    Future<void> openWide(WidgetTester t, int id) async {
      t.setWindowSize(const Size(1280, 800));
      await t.pumpWidget(env.app());
      await settle(t);
      GoRouter.of(t.element(find.byType(Scaffold).first)).go('/projects/$id/edit');
      await settleUntil(t, () => shown(find.byKey(const Key('tool-brush'))));
    }

    testWidgets('puts the tools in a panel right of the canvas', (t) async {
      await openWide(t, await seed(t));
      expect(find.byType(TwoPane), findsOneWidget);
      for (final key in ['tool-brush', 'current-color', 'replace-color', 'toggle-grid']) {
        expect(t.getTopLeft(find.byKey(Key(key))).dx, greaterThan(920), reason: key);
      }
      expect(t.getRect(find.byType(PatternViewport)).right, lessThanOrEqualTo(920));
      await tearDownApp(t);
    });

    testWidgets('narrowing the window keeps unsaved edits and the tool', (t) async {
      await openWide(t, await seed(t));
      await tap(t, find.byKey(const Key('tool-eraser')));
      await tapCell(t, 0, 0);
      await stroke(t, (0, 0), (1, 0));
      expect(enabled(t, 'undo'), isTrue);
      t.setWindowSize(const Size(600, 1000));
      await settle(t);
      expect(find.byType(TwoPane), findsNothing);
      expect(enabled(t, 'undo'), isTrue);
      expect(selected(t, 'eraser'), isTrue);
      expect(canSave(t), isTrue);
      await tearDownApp(t);
    });
  });

  group('keyboard', () {
    Future<void> keys(WidgetTester t, List<LogicalKeyboardKey> held, LogicalKeyboardKey key) async {
      for (final k in held) {
        await t.sendKeyDownEvent(k);
      }
      await t.sendKeyEvent(key);
      for (final k in held.reversed) {
        await t.sendKeyUpEvent(k);
      }
      await settle(t);
    }

    testWidgets('letters pick tools', (t) async {
      await openEditor(t, await seed(t));
      for (final (key, tool) in [
        (LogicalKeyboardKey.keyB, 'brush'),
        (LogicalKeyboardKey.keyE, 'eraser'),
        (LogicalKeyboardKey.keyI, 'picker'),
        (LogicalKeyboardKey.keyG, 'fill'),
        (LogicalKeyboardKey.keyV, 'move'),
      ]) {
        await keys(t, [], key);
        expect(selected(t, tool), isTrue, reason: tool);
      }
      await tearDownApp(t);
    });

    testWidgets('Ctrl or Cmd Z undoes; shift redoes; Ctrl Y redoes', (t) async {
      await openEditor(t, await seed(t));
      await tap(t, find.byKey(const Key('tool-eraser')));
      await stroke(t, (0, 0), (1, 0));
      await keys(t, [LogicalKeyboardKey.control], LogicalKeyboardKey.keyZ);
      expect(enabled(t, 'undo'), isFalse);
      await keys(t, [LogicalKeyboardKey.control, LogicalKeyboardKey.shift], LogicalKeyboardKey.keyZ);
      expect(enabled(t, 'undo'), isTrue);
      await keys(t, [LogicalKeyboardKey.meta], LogicalKeyboardKey.keyZ);
      expect(enabled(t, 'undo'), isFalse);
      await keys(t, [LogicalKeyboardKey.control], LogicalKeyboardKey.keyY);
      expect(enabled(t, 'undo'), isTrue);
      await tearDownApp(t);
    });

    testWidgets('Ctrl S saves, and only when there is something to save', (t) async {
      final id = await seed(t);
      await openEditor(t, id);
      await keys(t, [LogicalKeyboardKey.control], LogicalKeyboardKey.keyS);
      expect(find.text('已保存'), findsNothing);
      await tap(t, find.byKey(const Key('tool-eraser')));
      await stroke(t, (0, 0), (1, 0));
      await keys(t, [LogicalKeyboardKey.meta], LogicalKeyboardKey.keyS);
      await settleUntil(t, () => shown(find.text('已保存')));
      expect(canSave(t), isFalse);
      expect((await savedGrid(t, id)).at(0, 0), 0);
      await tearDownApp(t);
    });
  });

  testWidgets('space held for panning does not press a focused chip', (t) async {
    await openEditor(t, await seed(t));
    final grid = find.byKey(const Key('toggle-grid'));
    // The deepest widget in the chip: its nearest focus node is the chip's own.
    final inner = find.descendant(of: grid, matching: find.byWidgetPredicate((_) => true)).last;
    Focus.of(t.element(inner)).requestFocus();
    await t.pump();
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<FilterChip>(), isNotNull);
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await settle(t);
    expect(t.widget<FilterChip>(grid).selected, isTrue);
    await tearDownApp(t);
  });
}
