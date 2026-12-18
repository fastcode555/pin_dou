import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/editor/grid_edit.dart';
import '../../res/colours.dart';
import 'view_transform.dart';

/// A bead's color code and color, drawn on the cell when zoomed in.
typedef CellLabel = ({String code, int argb});

/// pan: one finger pans and taps; draw: one finger draws strokes.
/// Two fingers always pinch-zoom and pan. With a mouse, the wheel and a trackpad pinch zoom, and
/// a middle-button drag or a drag with space held pans in either mode.
enum ViewportMode { pan, draw }

/// Pan / pinch-zoom view of a [columns]×[rows] grid of cells, drawing only
/// what is on screen. Cells are reported in the grid's own coordinates.
class PatternViewport extends StatefulWidget {
  final int columns;
  final int rows;

  /// [columns]×[rows] pixels, one per cell; null draws an empty grid.
  final ui.Image? image;

  /// Cells drawn over [image]: index `y * columns + x` → ARGB (0 = empty).
  final Map<int, int> pending;

  final CellLabel? Function(int x, int y)? labelAt;
  final bool showGrid;
  final bool showLabels;

  /// Bold lines every this many cells (0 = none); hidden with [showGrid].
  final int majorEvery;

  /// Board lines every this many cells, always drawn (0 = none).
  final int boardEvery;
  final ViewportMode mode;

  final void Function(int x, int y)? onTapCell;
  final void Function(int x, int y)? onStrokeStart;
  final void Function(int x, int y)? onStrokeUpdate;
  final VoidCallback? onStrokeEnd;
  final VoidCallback? onStrokeCancel;

  const PatternViewport({
    super.key,
    required this.columns,
    required this.rows,
    required this.image,
    this.pending = const {},
    this.labelAt,
    this.showGrid = true,
    this.showLabels = true,
    this.majorEvery = 13,
    this.boardEvery = 0,
    this.mode = ViewportMode.pan,
    this.onTapCell,
    this.onStrokeStart,
    this.onStrokeUpdate,
    this.onStrokeEnd,
    this.onStrokeCancel,
  });

  @override
  State<PatternViewport> createState() => _PatternViewportState();
}

enum _Gesture {
  idle,

  /// One finger down in pan mode, not moved past the touch slop yet.
  press,
  pan,
  stroke,
  pinch,

  /// After a pinch: the fingers left pan, and nothing new starts until all
  /// are up.
  settle,
}

/// Most zoomed in, in screen pixels per cell (unless fitting needs more).
const double _maxCellPx = 48;

class _PatternViewportState extends State<PatternViewport> {
  ViewTransform? _view;
  Size _size = Size.zero;
  (int, int)? _fittedFor;

  /// The user moved the view: a new viewport size keeps it rather than refitting.
  bool _moved = false;
  final _labels = _LabelCache();

  final _pointers = <int, Offset>{};
  var _gesture = _Gesture.idle;
  int? _primary;
  Offset _downAt = Offset.zero;
  bool _strokeStarted = false;
  (int, int)? _strokeCell;
  (int, int)? _reported;
  double _pinchDistance = 0;
  Offset _pinchFocal = Offset.zero;

  /// Trackpad gesture so far: its scale and pan at the last update.
  double _padScale = 1;
  Offset _padPan = Offset.zero;

  Size get _cells => Size(widget.columns.toDouble(), widget.rows.toDouble());

  @override
  void dispose() {
    _labels.clear();
    super.dispose();
  }

  void _layout(Size size) {
    final grid = (widget.columns, widget.rows);
    if (_view == null || _fittedFor != grid || (size != _size && !_moved)) {
      _view = ViewTransform.fit(_cells, size);
      _fittedFor = grid;
      _moved = false;
    } else if (size != _size) {
      _view = _view!.clampTo(_cells, size);
    }
    _size = size;
  }

  void _setView(ViewTransform v) {
    final fit = ViewTransform.fit(_cells, _size).scale;
    final clamped = v.scale.clamp(fit * 0.5, math.max(_maxCellPx, fit)).toDouble();
    final next = ViewTransform(clamped, v.offset).clampTo(_cells, _size);
    if (next == _view) return;
    setState(() {
      _view = next;
      _moved = true;
    });
  }

  (int, int) _cellAt(Offset screen) {
    final s = _view!.toScene(screen);
    return (s.dx.floor(), s.dy.floor());
  }

  bool _inside(int x, int y) => x >= 0 && y >= 0 && x < widget.columns && y < widget.rows;

  /// Zoom limits: half the fitted size up to [_maxCellPx] per cell.
  ViewTransform _zoom(ViewTransform v, Offset focal, double factor) {
    final fit = ViewTransform.fit(_cells, _size).scale;
    return v.zoomAt(focal, factor, minScale: fit * 0.5, maxScale: math.max(_maxCellPx, fit));
  }

  void _onSignal(PointerSignalEvent e) {
    if (_view == null || e is! PointerScrollEvent) return;
    // Claimed here so a scrollable around the viewport does not scroll as well.
    GestureBinding.instance.pointerSignalResolver.register(e, (event) {
      final dy = (event as PointerScrollEvent).scrollDelta.dy;
      if (dy != 0) _setView(_zoom(_view!, event.localPosition, math.exp(-dy / 300)));
    });
  }

  void _onPadStart(PointerPanZoomStartEvent e) {
    _padScale = 1;
    _padPan = Offset.zero;
  }

  void _onPadUpdate(PointerPanZoomUpdateEvent e) {
    if (_view == null) return;
    final factor = _padScale > 0 && e.scale > 0 ? e.scale / _padScale : 1.0;
    _setView(_zoom(_view!.panBy(e.pan - _padPan), e.localPosition + e.pan, factor));
    _padScale = e.scale;
    _padPan = e.pan;
  }

  /// A drag that moves the view whatever the mode: middle mouse button, or space held.
  static bool _forcesPan(PointerDownEvent e) =>
      e.buttons & kMiddleMouseButton != 0 ||
      HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.space);

  void _onDown(PointerDownEvent e) {
    if (_view == null) return;
    _pointers[e.pointer] = e.localPosition;
    if (_pointers.length == 1) {
      _primary = e.pointer;
      _downAt = e.localPosition;
      if (_forcesPan(e)) {
        _gesture = _Gesture.pan;
      } else if (widget.mode == ViewportMode.draw) {
        _gesture = _Gesture.stroke;
        _strokeStarted = false;
        _strokeCell = null;
        _reported = null;
        _strokeTo(e.localPosition);
      } else {
        _gesture = _Gesture.press;
      }
    } else if (_pointers.length == 2 && _gesture != _Gesture.pinch) {
      if (_gesture == _Gesture.stroke && _strokeStarted) widget.onStrokeCancel?.call();
      _strokeStarted = false;
      _startPinch();
    }
  }

  void _onMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.localPosition;
    switch (_gesture) {
      case _Gesture.press:
        if ((e.localPosition - _downAt).distance > kTouchSlop) {
          _gesture = _Gesture.pan;
          _setView(_view!.panBy(e.localPosition - _downAt));
        }
      case _Gesture.pan:
      case _Gesture.settle:
        if (_pointers.length == 1) _setView(_view!.panBy(e.delta));
      case _Gesture.stroke:
        if (e.pointer == _primary) _strokeTo(e.localPosition);
      case _Gesture.pinch:
        _updatePinch();
      case _Gesture.idle:
        break;
    }
  }

  void _onUp(PointerEvent e, {required bool cancelled}) {
    if (_pointers.remove(e.pointer) == null) return;
    switch (_gesture) {
      case _Gesture.press:
        if (!cancelled) {
          final (x, y) = _cellAt(e.localPosition);
          if (_inside(x, y)) widget.onTapCell?.call(x, y);
        }
      case _Gesture.stroke:
        if (_strokeStarted) {
          cancelled ? widget.onStrokeCancel?.call() : widget.onStrokeEnd?.call();
        }
        _strokeStarted = false;
      case _Gesture.pinch:
        if (_pointers.length >= 2) {
          _startPinch();
          return;
        }
        _gesture = _Gesture.settle;
      case _Gesture.pan:
      case _Gesture.settle:
      case _Gesture.idle:
        break;
    }
    if (_pointers.isEmpty) {
      _gesture = _Gesture.idle;
      _primary = null;
    } else if (_gesture != _Gesture.settle && _gesture != _Gesture.pan) {
      _gesture = _Gesture.settle;
    }
  }

  void _strokeTo(Offset screen) {
    final cell = _cellAt(screen);
    final from = _strokeCell ?? cell;
    _strokeCell = cell;
    for (final c in lineCells(from.$1, from.$2, cell.$1, cell.$2)) {
      if (!_inside(c.x, c.y) || _reported == (c.x, c.y)) continue;
      _reported = (c.x, c.y);
      if (_strokeStarted) {
        widget.onStrokeUpdate?.call(c.x, c.y);
      } else {
        _strokeStarted = true;
        widget.onStrokeStart?.call(c.x, c.y);
      }
    }
  }

  (Offset, Offset) get _pair {
    final it = _pointers.values.iterator..moveNext();
    final a = it.current;
    it.moveNext();
    return (a, it.current);
  }

  void _startPinch() {
    _gesture = _Gesture.pinch;
    final (a, b) = _pair;
    _pinchFocal = (a + b) / 2;
    _pinchDistance = (a - b).distance;
  }

  void _updatePinch() {
    final (a, b) = _pair;
    final focal = (a + b) / 2, distance = (a - b).distance;
    final factor = _pinchDistance > 0 && distance > 0 ? distance / _pinchDistance : 1.0;
    _setView(_zoom(_view!.panBy(focal - _pinchFocal), focal, factor));
    _pinchFocal = focal;
    _pinchDistance = distance;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      _layout(box.biggest);
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onDown,
        onPointerMove: _onMove,
        onPointerUp: (e) => _onUp(e, cancelled: false),
        onPointerCancel: (e) => _onUp(e, cancelled: true),
        onPointerSignal: _onSignal,
        onPointerPanZoomStart: _onPadStart,
        onPointerPanZoomUpdate: _onPadUpdate,
        child: CustomPaint(
          size: box.biggest,
          painter: _ViewportPainter(
            view: _view!,
            columns: widget.columns,
            rows: widget.rows,
            image: widget.image,
            pending: widget.pending,
            labelAt: widget.labelAt,
            showGrid: widget.showGrid,
            showLabels: widget.showLabels,
            majorEvery: widget.majorEvery,
            boardEvery: widget.boardEvery,
            labels: _labels,
          ),
        ),
      );
    });
  }
}

/// Laid-out color codes, reused across frames; dropped when the size changes.
class _LabelCache {
  double _fontSize = 0;
  final _painters = <(String, bool), TextPainter>{};

  TextPainter get(String code, {required bool darkText, required double fontSize}) {
    if (fontSize != _fontSize) {
      clear();
      _fontSize = fontSize;
    }
    return _painters.putIfAbsent(
      (code, darkText),
      () => TextPainter(
        text: TextSpan(
          text: code,
          style: TextStyle(
            fontSize: fontSize,
            height: 1,
            color: darkText ? Colours.ink : Colours.card,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
  }

  void clear() {
    for (final p in _painters.values) {
      p.dispose();
    }
    _painters.clear();
  }
}

class _ViewportPainter extends CustomPainter {
  final ViewTransform view;
  final int columns;
  final int rows;
  final ui.Image? image;
  final Map<int, int> pending;
  final CellLabel? Function(int x, int y)? labelAt;
  final bool showGrid;
  final bool showLabels;
  final int majorEvery;
  final int boardEvery;
  final _LabelCache labels;

  _ViewportPainter({
    required this.view,
    required this.columns,
    required this.rows,
    required this.image,
    required this.pending,
    required this.labelAt,
    required this.showGrid,
    required this.showLabels,
    required this.majorEvery,
    required this.boardEvery,
    required this.labels,
  });

  Rect _cells(int x0, int y0, int x1, int y1) => Rect.fromPoints(
        view.toScreen(Offset(x0.toDouble(), y0.toDouble())),
        view.toScreen(Offset(x1.toDouble(), y1.toDouble())),
      );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final topLeft = view.toScene(Offset.zero), bottomRight = view.toScene(Offset(size.width, size.height));
    final x0 = topLeft.dx.floor().clamp(0, columns), y0 = topLeft.dy.floor().clamp(0, rows);
    final x1 = bottomRight.dx.ceil().clamp(0, columns), y1 = bottomRight.dy.ceil().clamp(0, rows);
    if (x1 <= x0 || y1 <= y0) return;
    final visible = _cells(x0, y0, x1, y1);
    canvas.drawRect(visible, Paint()..color = Colours.card);

    final img = image;
    if (img != null && img.width == columns && img.height == rows) {
      canvas.drawImageRect(
        img,
        Rect.fromLTRB(x0.toDouble(), y0.toDouble(), x1.toDouble(), y1.toDouble()),
        visible,
        Paint()..filterQuality = FilterQuality.none,
      );
    }

    if (pending.isNotEmpty) {
      final paint = Paint();
      for (final MapEntry(key: i, value: argb) in pending.entries) {
        final x = i % columns, y = i ~/ columns;
        if (x < x0 || x >= x1 || y < y0 || y >= y1) continue;
        paint.color = argb == 0 ? Colours.card : Color(argb);
        canvas.drawRect(_cells(x, y, x + 1, y + 1), paint);
      }
    }

    void lines(int every, Paint paint) {
      for (var x = (x0 + every - 1) ~/ every * every; x <= x1; x += every) {
        final sx = view.toScreen(Offset(x.toDouble(), 0)).dx;
        canvas.drawLine(Offset(sx, visible.top), Offset(sx, visible.bottom), paint);
      }
      for (var y = (y0 + every - 1) ~/ every * every; y <= y1; y += every) {
        final sy = view.toScreen(Offset(0, y.toDouble())).dy;
        canvas.drawLine(Offset(visible.left, sy), Offset(visible.right, sy), paint);
      }
    }

    final s = view.scale;
    if (showGrid && s >= 6) lines(1, Paint()..color = Colours.ink.withValues(alpha: 0.12));
    if (showGrid && s >= 3 && majorEvery > 0) {
      lines(majorEvery, Paint()..color = Colours.ink.withValues(alpha: 0.4));
    }
    final strong = Paint()
      ..color = Colours.ink.withValues(alpha: 0.85)
      ..strokeWidth = 2;
    if (boardEvery > 0) lines(boardEvery, strong);
    canvas.drawRect(
      _cells(0, 0, columns, rows),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = strong.color
        ..strokeWidth = 2,
    );

    final label = labelAt;
    if (showLabels && label != null && s >= 16) {
      final fontSize = (s * 0.38).clamp(8, 14).roundToDouble();
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final l = label(x, y);
          if (l == null) continue;
          final r = (l.argb >> 16) & 0xFF, g = (l.argb >> 8) & 0xFF, b = l.argb & 0xFF;
          final tp = labels.get(l.code, darkText: 0.299 * r + 0.587 * g + 0.114 * b > 150, fontSize: fontSize);
          tp.paint(canvas, view.toScreen(Offset(x + 0.5, y + 0.5)) - Offset(tp.width / 2, tp.height / 2));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_ViewportPainter old) =>
      old.view != view ||
      old.columns != columns ||
      old.rows != rows ||
      old.image != image ||
      !identical(old.pending, pending) ||
      old.labelAt != labelAt ||
      old.showGrid != showGrid ||
      old.showLabels != showLabels ||
      old.majorEvery != majorEvery ||
      old.boardEvery != boardEvery;
}
