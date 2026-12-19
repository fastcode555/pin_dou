import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../app/providers.dart';
import '../../core/boards/board_layout.dart';
import '../../core/boards/progress.dart';
import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../../core/grid/grid_raster.dart';
import '../../data/project_store.dart';
import '../../res/candy_theme.dart';
import '../../res/colours.dart';
import '../../res/tailwind_ext.dart';
import '../common/candy/bead_art.dart';
import '../common/image_codec.dart';
import '../pattern/pattern_viewport.dart';
import '../project/project_loader.dart';
import 'board_celebration.dart';
import 'screen_awake.dart';

/// F8: beading one board, marking beads as they are placed. The screen stays
/// on while the page is open.
class BeadModePage extends ConsumerStatefulWidget {
  final int projectId;
  final String board;

  const BeadModePage({super.key, required this.projectId, required this.board});

  @override
  ConsumerState<BeadModePage> createState() => _BeadModePageState();
}

class _BeadModePageState extends ConsumerState<BeadModePage> {
  late final KeepAwake _awake = ref.read(keepAwakeProvider);

  @override
  void initState() {
    super.initState();
    _awake.hold();
  }

  @override
  void dispose() {
    _awake.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProjectLoader(
        key: const Key('page-bead'),
        id: widget.projectId,
        builder: (context, detail, palette) => _BeadMode(detail: detail, palette: palette, board: widget.board),
      );
}

/// Beads of one color on the board: palette index, how many, how many placed.
typedef _ColorCount = ({int index, int total, int placed});

class _BeadMode extends ConsumerStatefulWidget {
  final ProjectDetail detail;
  final Palette palette;
  final String board;

  const _BeadMode({required this.detail, required this.palette, required this.board});

  @override
  ConsumerState<_BeadMode> createState() => _BeadModeState();
}

class _BeadModeState extends ConsumerState<_BeadMode> {
  /// Snack bars belong to this page and leave with it.
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  late final BoardLayout _layout = widget.detail.info.layout;
  late final List<String> _boards = _layout.boardIds;
  late String _board = _boards.contains(widget.board) ? widget.board : _boards.first;
  late GridRect _rect = _layout.rectOf(_board);

  /// This page's progress is the one being kept; every change is saved.
  late final BoardProgress _progress = widget.detail.info.progress.copy();

  /// Boards celebrated while this page is open: each only once.
  final Set<String> _celebrated = {};

  /// Palette index of the color shown alone, others dimmed.
  int? _highlight;
  bool _mirrored = false;

  ui.Image? _image;
  int _generation = 0;

  int get _pegs => _layout.type.pegs;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void didUpdateWidget(_BeadMode old) {
    super.didUpdateWidget(old);
    if (!identical(old.detail.grid, widget.detail.grid) || !identical(old.palette, widget.palette)) _render();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  void _render() {
    final generation = ++_generation;
    final board = _board;
    final raster = regionToRaster(widget.detail.grid, widget.palette, _rect,
        highlight: _highlight, placed: (local) => _progress.isPlaced(board, local), mirrored: _mirrored);
    rgbaToUiImage(raster).then((img) {
      if (!mounted || generation != _generation) {
        img.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = img;
      });
    });
  }

  /// The board column under screen column [x].
  int _realX(int x) => _mirrored ? _pegs - 1 - x : x;

  int _valueAt(int x, int y) => widget.detail.grid.at(_rect.x + x, _rect.y + y);

  Future<void> _save() async {
    try {
      await ref.read(projectStoreProvider).saveProgress(widget.detail.info.id, _progress.copy());
    } catch (e) {
      _messenger.currentState?.showSnackBar(SnackBar(content: '进度保存失败：$e'.text.mk));
    }
  }

  void _setMarks(String board, List<int> locals, bool placed) {
    if (!mounted) return;
    final before = boardTally(widget.detail.grid, _progress, board);
    setState(() {
      for (final local in locals) {
        _progress.setPlaced(board, local, placed);
      }
    });
    _render();
    _save();
    final after = boardTally(widget.detail.grid, _progress, board);
    // Only a board with beads that just became complete; an empty board counts as 100 % but never celebrates.
    if (after.total > 0 && before.placed < before.total && after.placed == after.total) _celebrate(board);
  }

  bool _done(String board) {
    final t = boardTally(widget.detail.grid, _progress, board);
    return t.placed == t.total;
  }

  void _celebrate(String board) {
    if (!_celebrated.add(board)) return;
    final at = _boards.indexOf(board);
    final next = [..._boards.skip(at + 1), ..._boards.take(at)].where((b) => !_done(b)).firstOrNull;
    BoardCelebration.show(
      context,
      title: next == null ? '整幅作品完成！' : '$board 拼完啦！',
      beads: next == null ? 80 : 40,
      hasNext: next != null,
      onNext: () {
        if (mounted && next != null) _switchTo(next);
      },
    );
  }

  void _tapCell(int x, int y) {
    final rx = _realX(x);
    if (_valueAt(rx, y) == 0) return;
    final local = y * _pegs + rx;
    _setMarks(_board, [local], !_progress.isPlaced(_board, local));
  }

  /// Marks every bead of [index] on this board, or clears them all when none
  /// is left; 撤销 flips back exactly the beads this changed.
  void _markColor(int index) {
    final board = _board;
    final locals = [
      for (var y = 0; y < _pegs; y++)
        for (var x = 0; x < _pegs; x++)
          if (_valueAt(x, y) == index + 1) y * _pegs + x,
    ];
    final place = locals.any((l) => !_progress.isPlaced(board, l));
    final changed = [for (final l in locals) if (_progress.isPlaced(board, l) != place) l];
    _setMarks(board, changed, place);
    final code = widget.palette.colors[index].code;
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: (place ? '已把 $code 全部标为已拼' : '已取消 $code 的已拼标记').text.mk,
        action: SnackBarAction(label: '撤销', onPressed: () => _setMarks(board, changed, !place)),
      ));
  }

  void _toggleHighlight(int index) {
    setState(() => _highlight = _highlight == index ? null : index);
    _render();
  }

  void _toggleMirror() {
    setState(() => _mirrored = !_mirrored);
    _render();
  }

  void _switchTo(String board) {
    setState(() {
      _board = board;
      _rect = _layout.rectOf(board);
      _highlight = null;
    });
    _render();
  }

  CellLabel? _labelAt(int x, int y) {
    final rx = _realX(x);
    final v = _valueAt(rx, y);
    if (v == 0 || (_highlight != null && v - 1 != _highlight)) return null;
    final c = widget.palette.colors[v - 1];
    return (code: c.code, argb: _progress.isPlaced(_board, y * _pegs + rx) ? placedArgb(c.argb) : c.argb);
  }

  /// Colors on this board, most beads first (equal counts by palette index).
  List<_ColorCount> _colors() {
    final totals = <int, int>{}, placed = <int, int>{};
    for (var y = 0; y < _pegs; y++) {
      for (var x = 0; x < _pegs; x++) {
        final v = _valueAt(x, y);
        if (v == 0) continue;
        totals.update(v - 1, (n) => n + 1, ifAbsent: () => 1);
        if (_progress.isPlaced(_board, y * _pegs + x)) placed.update(v - 1, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return [for (final MapEntry(:key, :value) in totals.entries) (index: key, total: value, placed: placed[key] ?? 0)]
      ..sort((a, b) {
        final byCount = b.total.compareTo(a.total);
        return byCount != 0 ? byCount : a.index.compareTo(b.index);
      });
  }

  Widget _chip(_ColorCount c) {
    final color = widget.palette.colors[c.index];
    final left = c.total - c.placed;
    return container.center.child(
      ChoiceChip(
        key: Key('chip-${color.code}'),
        showCheckmark: false,
        selected: _highlight == c.index,
        onSelected: (_) => _toggleHighlight(c.index),
        side: _highlight == c.index ? const BorderSide(color: Colours.brandSoft, width: 2) : null,
        avatar: BeadDot(color: Color(color.argb), size: 18),
        label: row.min.spacing6.children([
          color.code.text.ink.f14.mk,
          (left == 0 ? '✓' : '剩 $left').text.inkSub.f12.mk,
        ]),
      ),
    ).click(onLongPress: () => _markColor(c.index), debounce: false);
  }

  @override
  Widget build(BuildContext context) {
    final tally = boardTally(widget.detail.grid, _progress, _board);
    final title = tally.total == 0
        ? '$_board · 空板'.text.f18.bold.mk
        : textRich.f18.bold.ink.children([
            TextSpan(text: '$_board · 已拼 '),
            TextSpan(text: '${percentOf(tally)}%', style: const TextStyle(fontFamily: pixelFont, fontSize: 17)),
          ]);
    final at = _boards.indexOf(_board);
    final colors = _colors();
    return ScaffoldMessenger(
      key: _messenger,
      child: Scaffold(
        appBar: AppBar(
          title: title,
          actions: [
            IconButton(
              key: const Key('mirror'),
              tooltip: '镜像',
              isSelected: _mirrored,
              onPressed: _toggleMirror,
              icon: const Icon(Icons.flip),
            ),
            IconButton(
              key: const Key('prev-board'),
              tooltip: '上一块',
              onPressed: at > 0 ? () => _switchTo(_boards[at - 1]) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              key: const Key('next-board'),
              tooltip: '下一块',
              onPressed: at < _boards.length - 1 ? () => _switchTo(_boards[at + 1]) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        body: PatternViewport(
          columns: _pegs,
          rows: _pegs,
          image: _image,
          labelAt: _labelAt,
          onTapCell: _tapCell,
        ),
        bottomNavigationBar: SafeArea(
          child: colors.isEmpty
              ? container.h56.center.child('这块板没有豆子'.text.inkSub.f13.mk)
              : listview.horizontal.h56.ph12.separated8.dataBuilder(colors, (context, i, c) => _chip(c)),
        ),
      ),
    );
  }
}
