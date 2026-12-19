import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../app/providers.dart';
import '../../core/color/palette.dart';
import '../../core/editor/edit_history.dart';
import '../../core/editor/grid_edit.dart';
import '../../core/grid/bead_grid.dart';
import '../../core/grid/grid_raster.dart';
import '../../data/project_store.dart';
import '../../res/tailwind_ext.dart';
import '../common/adaptive.dart';
import '../common/candy/bead_art.dart';
import '../common/candy/candy_card.dart';
import '../common/candy/candy_group.dart';
import '../common/image_codec.dart';
import '../common/thumbnail.dart';
import '../create/discard_dialog.dart';
import '../pattern/pattern_viewport.dart';
import '../project/project_loader.dart';
import 'color_picker_sheet.dart';

enum EditorTool { move, brush, eraser, picker, fill }

const _toolNames = {
  EditorTool.move: '移动',
  EditorTool.brush: '画笔',
  EditorTool.eraser: '橡皮',
  EditorTool.picker: '吸管',
  EditorTool.fill: '油漆桶',
};

/// F6: hand-editing a saved pattern. Edits stay in memory until 保存.
class EditorPage extends StatelessWidget {
  final int projectId;

  const EditorPage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) => ProjectLoader(
        key: const Key('page-editor'),
        id: projectId,
        builder: (context, detail, palette) => _Editor(detail: detail, palette: palette),
      );
}

class _Editor extends ConsumerStatefulWidget {
  final ProjectDetail detail;
  final Palette palette;

  const _Editor({required this.detail, required this.palette});

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  /// The grid being edited; the saved one is left alone until 保存.
  late final BeadGrid _grid = widget.detail.grid.copy();
  final _history = EditHistory();

  /// [EditHistory.topSerial] when last saved (null: as opened).
  int? _savedTop;
  var _tool = EditorTool.move;

  /// Palette index of the current color.
  late int _color = _mostUsed();
  bool _showGrid = true;
  bool _showCodes = true;
  bool _saving = false;
  bool _leaving = false;

  GridEditBuilder? _stroke;

  /// Rendered grid, one pixel per cell.
  ui.Image? _image;
  int _imageRequest = 0;

  /// Cells whose color in [_image] may be out of date: index → ARGB (0 = empty).
  final Map<int, int> _overlay = {};

  bool get _dirty => _history.topSerial != _savedTop;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void didUpdateWidget(_Editor old) {
    super.didUpdateWidget(old);
    if (!identical(old.palette, widget.palette)) _render();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  int _argb(int value) => value == 0 ? 0 : widget.palette.colors[value - 1].argb;

  /// Palette indices in the grid, most used first (equal counts by index).
  List<int> _used() {
    final counts = _grid.counts();
    return counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
  }

  int _mostUsed() {
    final used = _used();
    return used.isEmpty ? 0 : used.first;
  }

  /// Renders the grid again; overlay cells it already shows are dropped once
  /// the image is in.
  void _render() {
    final request = ++_imageRequest;
    final shown = Map.of(_overlay);
    rgbaToUiImage(gridToRaster(_grid, widget.palette)).then((img) {
      if (!mounted || request != _imageRequest) {
        img.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = img;
        _overlay.removeWhere((i, argb) => shown[i] == argb);
      });
    });
  }

  /// Brings overlay cells in line with the grid after a change elsewhere.
  void _resyncOverlay() {
    for (final i in _overlay.keys) {
      _overlay[i] = _argb(_grid.cells[i]);
    }
  }

  void _commit(GridEdit edit) {
    _history.push(edit);
    if (edit.isEmpty) return;
    _resyncOverlay();
    _render();
  }

  void _paint(int x, int y) {
    final s = _stroke;
    if (s == null || x < 0 || y < 0 || x >= _grid.width || y >= _grid.height) return;
    final value = _tool == EditorTool.eraser ? 0 : _color + 1;
    s.set(x, y, value);
    setState(() => _overlay[y * _grid.width + x] = _argb(value));
  }

  /// Ends a stroke still in progress (another finger can tap a button
  /// mid-stroke), so history and grid stay in step. The rest of that stroke
  /// is ignored.
  void _flushStroke() {
    final s = _stroke;
    if (s == null) return;
    _stroke = null;
    _commit(s.build());
  }

  void _strokeStart(int x, int y) {
    _stroke = GridEditBuilder(_grid);
    _paint(x, y);
  }

  void _strokeEnd() {
    final s = _stroke;
    if (s == null) return;
    _stroke = null;
    setState(() => _commit(s.build()));
  }

  void _strokeCancel() {
    final s = _stroke;
    if (s == null) return;
    _stroke = null;
    final touched = s.pending.keys.toList();
    s.revert();
    setState(() {
      for (final i in touched) {
        _overlay[i] = _argb(_grid.cells[i]);
      }
    });
  }

  void _tapCell(int x, int y) {
    _flushStroke();
    switch (_tool) {
      case EditorTool.picker:
        final v = _grid.at(x, y);
        if (v == 0) return;
        setState(() {
          _color = v - 1;
          _tool = EditorTool.brush;
        });
      case EditorTool.fill:
        setState(() => _commit(floodFill(_grid, x, y, _color + 1)));
      case EditorTool.move:
      case EditorTool.brush:
      case EditorTool.eraser:
        break;
    }
  }

  void _undo() => setState(() {
        _flushStroke();
        if (_history.undo(_grid)) {
          _resyncOverlay();
          _render();
        }
      });

  void _redo() => setState(() {
        _flushStroke();
        if (_history.redo(_grid)) {
          _resyncOverlay();
          _render();
        }
      });

  Future<void> _chooseColor() async {
    final i = await showColorPicker(context, palette: widget.palette, used: _used(), title: '选择颜色');
    if (i != null && mounted) setState(() => _color = i);
  }

  Future<void> _replaceColor() async {
    final used = _used();
    final counts = _grid.counts();
    final from = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            CandyGroup(title: '把哪个颜色换掉？', children: [
              for (final i in used)
                ListTile(
                  key: Key('replace-from-${widget.palette.colors[i].code}'),
                  leading: BeadDot(color: Color(widget.palette.colors[i].argb), size: 28),
                  title: '${widget.palette.colors[i].code} · ${counts[i]} 颗'.text.ink.f15.mk,
                  onTap: () => Navigator.pop(context, i),
                ),
            ]),
          ],
        ),
      ),
    );
    if (from == null || !mounted) return;
    final to = await showColorPicker(context, palette: widget.palette, used: used, title: '换成…');
    if (to == null || to == from || !mounted) return;
    setState(() {
      _flushStroke();
      _commit(replaceColor(_grid, from: from + 1, to: to + 1));
    });
  }

  Future<void> _save() async {
    setState(() {
      _flushStroke();
      _saving = true;
    });
    final top = _history.topSerial;
    final grid = _grid.copy();
    try {
      final thumb = await thumbnailPng(grid, widget.palette);
      await ref.read(projectStoreProvider).saveEdits(widget.detail.info.id, grid: grid, thumbnailPng: thumb);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: '保存失败：$e'.text.mk));
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _savedTop = top;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: '已保存'.text.mk));
  }

  Future<void> _onPop(bool didPop) async {
    if (didPop || _saving) return;
    final discard = await confirmDiscard(context, isNew: false);
    if (!discard || !mounted) return;
    _leaving = true;
    Navigator.of(context).pop();
  }

  CellLabel? _labelAt(int x, int y) {
    final v = _grid.at(x, y);
    if (v == 0) return null;
    final c = widget.palette.colors[v - 1];
    return (code: c.code, argb: c.argb);
  }

  /// Keeps the canvas (and its zoom) when the window crosses the wide breakpoint.
  final _viewportKey = GlobalKey();

  Widget _toolChips() => wrap.spacing8.runSpacing4.children([
        for (final tool in EditorTool.values)
          ChoiceChip(
            key: Key('tool-${tool.name}'),
            label: _toolNames[tool]!.text.mk,
            selected: _tool == tool,
            showCheckmark: false,
            onSelected: (_) => setState(() => _tool = tool),
          ),
      ]);

  Widget _currentColor() {
    final current = widget.palette.colors[_color];
    return container.key(const Key('current-color')).card.rounded14.border1.borderCardEdge.ph10.pv6.child(
          row.min.spacing6.children([
            BeadDot(color: Color(current.argb), size: 22),
            current.code.text.ink.f14.bold.mk,
            Icons.expand_more.icon.inkSub.s18.mk,
          ]),
        ).click(onTap: _chooseColor);
  }

  Widget _replaceButton() =>
      TextButton(key: const Key('replace-color'), onPressed: _replaceColor, child: '整色替换'.text.mk);

  List<Widget> _toggles() => [
        FilterChip(
          key: const Key('toggle-grid'),
          label: '网格'.text.mk,
          selected: _showGrid,
          onSelected: (v) => setState(() => _showGrid = v),
        ),
        FilterChip(
          key: const Key('toggle-codes'),
          label: '色号'.text.mk,
          selected: _showCodes,
          onSelected: (v) => setState(() => _showCodes = v),
        ),
      ];

  /// The tools under the canvas on a phone, on a candy card.
  Widget _bottomBar() => SafeArea(
        child: container.ph12.pt8.pb10.child(CandyCard(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: column.min.crossStretch.spacing8.children([
            _toolChips(),
            wrap.crossCenter.spacing8.runSpacing4.children([_currentColor(), _replaceButton(), ..._toggles()]),
          ]),
        )),
      );

  /// The tools beside the canvas in a wide window, grouped on candy cards.
  Widget _sidePanel() {
    Widget group(String title, Widget child) => CandyCard(
          padding: const EdgeInsets.all(14),
          child: column.crossStart.spacing10.children([title.text.inkSub.f13.bold.mk, child]),
        );
    return SingleChildScrollView(
      child: column.crossStretch.p16.spacing14.children([
        group('工具', _toolChips()),
        group('颜色', row.spacing8.children([_currentColor(), _replaceButton()])),
        group('显示', wrap.spacing8.children(_toggles())),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drawing = _tool == EditorTool.brush || _tool == EditorTool.eraser;
    final wide = isWide(context);
    final viewport = PatternViewport(
      key: _viewportKey,
      columns: _grid.width,
      rows: _grid.height,
      image: _image,
      pending: Map.of(_overlay),
      labelAt: _labelAt,
      showGrid: _showGrid,
      showLabels: _showCodes,
      boardEvery: widget.detail.info.board.pegs,
      mode: drawing ? ViewportMode.draw : ViewportMode.pan,
      onTapCell: _tapCell,
      onStrokeStart: _strokeStart,
      onStrokeUpdate: _paint,
      onStrokeEnd: _strokeEnd,
      onStrokeCancel: _strokeCancel,
    );
    return PopScope(
      canPop: !_saving && (!_dirty || _leaving),
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
      child: CallbackShortcuts(bindings: _shortcuts(), child: Focus(autofocus: true, child: Scaffold(
        appBar: AppBar(
          title: '编辑图纸'.text.f18.bold.mk,
          actions: [
            IconButton(
              key: const Key('undo'),
              tooltip: '撤销',
              onPressed: _history.canUndo && !_saving ? _undo : null,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              key: const Key('redo'),
              tooltip: '重做',
              onPressed: _history.canRedo && !_saving ? _redo : null,
              icon: const Icon(Icons.redo),
            ),
            TextButton(
              key: const Key('save-edits'),
              onPressed: _dirty && !_saving ? _save : null,
              child: '保存'.text.mk,
            ),
          ],
        ),
        body: wide ? TwoPane(main: viewport, side: _sidePanel()) : viewport,
        bottomNavigationBar: wide ? null : _bottomBar(),
      ))),
    );
  }

  /// ⌘ on macOS and Ctrl elsewhere; both are bound everywhere, as neither means anything else here.
  Map<ShortcutActivator, VoidCallback> _shortcuts() {
    void ifCan(bool can, VoidCallback run) {
      if (can && !_saving) run();
    }

    void undo() => ifCan(_history.canUndo, _undo);
    void redo() => ifCan(_history.canRedo, _redo);
    void save() => ifCan(_dirty, _save);
    void pick(EditorTool t) => setState(() => _tool = t);
    const z = LogicalKeyboardKey.keyZ;
    return {
      const SingleActivator(z, control: true): undo,
      const SingleActivator(z, meta: true): undo,
      const SingleActivator(z, control: true, shift: true): redo,
      const SingleActivator(z, meta: true, shift: true): redo,
      const SingleActivator(LogicalKeyboardKey.keyY, control: true): redo,
      const SingleActivator(LogicalKeyboardKey.keyS, control: true): save,
      const SingleActivator(LogicalKeyboardKey.keyS, meta: true): save,
      const SingleActivator(LogicalKeyboardKey.keyB): () => pick(EditorTool.brush),
      const SingleActivator(LogicalKeyboardKey.keyE): () => pick(EditorTool.eraser),
      const SingleActivator(LogicalKeyboardKey.keyI): () => pick(EditorTool.picker),
      const SingleActivator(LogicalKeyboardKey.keyG): () => pick(EditorTool.fill),
      const SingleActivator(LogicalKeyboardKey.keyV): () => pick(EditorTool.move),
      // Space is held to pan (see PatternViewport): taken here so it does not press a focused chip,
      // nor end unhandled at the system (a beep on macOS).
      const SingleActivator(LogicalKeyboardKey.space): () {},
    };
  }
}
