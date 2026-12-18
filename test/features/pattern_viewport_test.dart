import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/features/pattern/pattern_viewport.dart';

import '../helpers/viewport.dart';

void main() {
  Future<void> pump(WidgetTester t, PatternViewport v) =>
      t.pumpWidget(MaterialApp(home: Scaffold(body: v)));

  PatternViewport drawing(List<String> events, {int columns = 10, int rows = 10}) => PatternViewport(
        columns: columns,
        rows: rows,
        image: null,
        mode: ViewportMode.draw,
        onStrokeStart: (x, y) => events.add('start $x,$y'),
        onStrokeUpdate: (x, y) => events.add('update $x,$y'),
        onStrokeEnd: () => events.add('end'),
        onStrokeCancel: () => events.add('cancel'),
      );

  testWidgets('tap reports the cell under the finger', (t) async {
    final taps = <(int, int)>[];
    await pump(t, PatternViewport(columns: 10, rows: 10, image: null, onTapCell: (x, y) => taps.add((x, y))));
    await t.tapAt(cellCenter(t, 3, 4, columns: 10, rows: 10));
    expect(taps, [(3, 4)]);
  });

  testWidgets('taps outside the pattern report nothing', (t) async {
    final taps = <(int, int)>[];
    await pump(t, PatternViewport(columns: 10, rows: 10, image: null, onTapCell: (x, y) => taps.add((x, y))));
    await t.tapAt(t.getRect(find.byType(PatternViewport)).topLeft + const Offset(3, 3));
    expect(taps, isEmpty);
  });

  testWidgets('dragging pans instead of tapping', (t) async {
    final taps = <(int, int)>[];
    await pump(t, PatternViewport(columns: 10, rows: 10, image: null, onTapCell: (x, y) => taps.add((x, y))));
    final at = cellCenter(t, 3, 4, columns: 10, rows: 10);
    await t.dragFrom(at, const Offset(80, 0));
    await t.pump();
    expect(taps, isEmpty);
    await t.tapAt(at);
    expect(taps.single.$2, 4);
    expect(taps.single.$1, lessThan(3));
  });

  testWidgets('one finger draws through every cell it crosses', (t) async {
    final events = <String>[];
    await pump(t, drawing(events));
    final g = await t.startGesture(cellCenter(t, 1, 1, columns: 10, rows: 10));
    await g.moveTo(cellCenter(t, 6, 1, columns: 10, rows: 10));
    await g.up();
    expect(events, ['start 1,1', 'update 2,1', 'update 3,1', 'update 4,1', 'update 5,1', 'update 6,1', 'end']);
  });

  testWidgets('a stroke from outside starts at the first cell it reaches', (t) async {
    final events = <String>[];
    await pump(t, drawing(events));
    final box = t.getRect(find.byType(PatternViewport));
    final inside = cellCenter(t, 0, 2, columns: 10, rows: 10);
    final g = await t.startGesture(Offset(box.left + 2, inside.dy));
    expect(events, isEmpty);
    await g.moveTo(cellCenter(t, 1, 2, columns: 10, rows: 10));
    await g.up();
    expect(events, ['start 0,2', 'update 1,2', 'end']);
  });

  testWidgets('a second finger cancels the stroke and zooms', (t) async {
    final events = <String>[];
    await pump(t, drawing(events, columns: 52, rows: 52));
    final c = t.getRect(find.byType(PatternViewport)).center;
    final probe = cellCenter(t, 1, 1, columns: 52, rows: 52);
    final a = await t.startGesture(c - const Offset(40, 0));
    expect(events.single, startsWith('start'));
    final b = await t.startGesture(c + const Offset(40, 0));
    expect(events.last, 'cancel');
    await a.moveTo(c - const Offset(80, 0));
    await b.moveTo(c + const Offset(80, 0));
    // No new stroke until every finger is up.
    await a.up();
    await b.moveBy(const Offset(10, 0));
    await b.up();
    await t.pump();
    expect(events, hasLength(2));
    await t.tapAt(probe);
    // Twice the size about the centre: the old spot of cell (1,1) is now well inside.
    expect(events[2], isNot('start 1,1'));
    expect(events.last, 'end');
  });

  testWidgets('codes are asked for only when cells are big enough', (t) async {
    var asked = 0;
    CellLabel? label(int x, int y) {
      asked++;
      return (code: 'A1', argb: 0xFF808080);
    }

    await pump(t, PatternViewport(columns: 10, rows: 10, image: null, labelAt: label));
    expect(asked, 100);
    asked = 0;
    await pump(t, PatternViewport(columns: 312, rows: 312, image: null, labelAt: label));
    expect(asked, 0);
    await pump(t, PatternViewport(columns: 10, rows: 10, image: null, labelAt: label, showLabels: false));
    expect(asked, 0);
  });

  testWidgets('pending cells are painted over the image', (t) async {
    await pump(t, const PatternViewport(columns: 10, rows: 10, image: null, pending: {12: 0xFF123456}));
    final paint = find.descendant(of: find.byType(PatternViewport), matching: find.byType(CustomPaint));
    // White behind the cells first, then the pending cell on top.
    expect(
      t.renderObject(paint.first),
      paints
        ..rect(color: const Color(0xFFFFFFFF))
        ..rect(color: const Color(0xFF123456)),
    );
  });

  group('mouse and trackpad', () {
    /// Taps [at] and returns the cell reported.
    Future<(int, int)> cellAt(WidgetTester t, List<(int, int)> taps, Offset at) async {
      await t.tapAt(at);
      return taps.removeLast();
    }

    Future<List<(int, int)>> pumpPan(WidgetTester t) async {
      final taps = <(int, int)>[];
      await pump(t, PatternViewport(columns: 52, rows: 52, image: null, onTapCell: (x, y) => taps.add((x, y))));
      return taps;
    }

    testWidgets('the wheel zooms in around the pointer', (t) async {
      final taps = await pumpPan(t);
      final at = cellCenter(t, 40, 40, columns: 52, rows: 52);
      final beside = cellCenter(t, 41, 40, columns: 52, rows: 52);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await t.sendEventToBinding(mouse.hover(at));
      await t.sendEventToBinding(mouse.scroll(const Offset(0, -300)));
      await t.pump();
      expect(await cellAt(t, taps, at), (40, 40));
      // Cells got bigger: one fitted cell to the right is still the same cell.
      expect(await cellAt(t, taps, beside), (40, 40));
    });

    testWidgets('scrolling down zooms out no further than half the fitted size', (t) async {
      final taps = await pumpPan(t);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      final box = t.getRect(find.byType(PatternViewport));
      await t.sendEventToBinding(mouse.hover(box.center));
      for (var i = 0; i < 10; i++) {
        await t.sendEventToBinding(mouse.scroll(const Offset(0, 300)));
      }
      await t.pump();
      // At half size the pattern spans a quarter of the box each side of the centre.
      expect(await cellAt(t, taps, box.center), (26, 26));
      await t.tapAt(box.topLeft + const Offset(4, 4));
      expect(taps, isEmpty);
    });

    testWidgets('a trackpad pinch zooms around the fingers', (t) async {
      final taps = await pumpPan(t);
      final at = cellCenter(t, 40, 40, columns: 52, rows: 52);
      final beside = cellCenter(t, 41, 40, columns: 52, rows: 52);
      final pad = TestPointer(2, PointerDeviceKind.trackpad);
      await t.sendEventToBinding(pad.panZoomStart(at));
      await t.sendEventToBinding(pad.panZoomUpdate(at, scale: 3));
      await t.sendEventToBinding(pad.panZoomEnd());
      await t.pump();
      expect(await cellAt(t, taps, at), (40, 40));
      expect(await cellAt(t, taps, beside), (40, 40));
    });

    testWidgets('a middle-button drag pans instead of drawing', (t) async {
      final events = <String>[];
      await pump(t, drawing(events));
      final g = await t.startGesture(cellCenter(t, 1, 1, columns: 10, rows: 10),
          kind: PointerDeviceKind.mouse, buttons: kMiddleMouseButton);
      await g.moveTo(cellCenter(t, 6, 1, columns: 10, rows: 10));
      await g.up();
      expect(events, isEmpty);
    });

    testWidgets('holding space turns a drag into panning', (t) async {
      final events = <String>[];
      await pump(t, drawing(events));
      await t.sendKeyDownEvent(LogicalKeyboardKey.space);
      final g = await t.startGesture(cellCenter(t, 1, 1, columns: 10, rows: 10), kind: PointerDeviceKind.mouse);
      await g.moveTo(cellCenter(t, 6, 1, columns: 10, rows: 10));
      // Letting go of space mid-drag does not turn the rest into a stroke.
      await t.sendKeyUpEvent(LogicalKeyboardKey.space);
      await g.moveTo(cellCenter(t, 7, 1, columns: 10, rows: 10));
      await g.up();
      expect(events, isEmpty);
      // With space up again, a press draws (on a fresh, fitted view).
      await pump(t, drawing(<String>[], columns: 9)); // another grid size refits the view
      await pump(t, drawing(events));
      final h = await t.startGesture(cellCenter(t, 1, 1, columns: 10, rows: 10), kind: PointerDeviceKind.mouse);
      await h.up();
      expect(events.first, startsWith('start'));
    });
  });
}
