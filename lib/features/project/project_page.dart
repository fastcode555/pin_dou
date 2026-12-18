import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../common/adaptive.dart';
import '../../app/providers.dart';
import '../../core/boards/progress.dart';
import '../../core/color/palette.dart';
import '../../core/grid/grid_raster.dart';
import '../../data/project_store.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/format.dart';
import '../common/image_codec.dart';
import '../create/draft.dart';
import 'project_loader.dart';

/// What regenerating a project throws away; null when nothing is lost.
String? regenerateWarning({required bool hasEdits, required bool hasProgress}) =>
    switch ((hasEdits, hasProgress)) {
      (true, true) => '将重新生成，手动修改会丢失，拼豆进度会清空。',
      (true, false) => '将重新生成，手动修改会丢失。',
      (false, true) => '将重新生成，拼豆进度会清空。',
      (false, false) => null,
    };

/// F7: a saved project's boards with their progress, and the ways into
/// editing, beading, usage and re-tuning.
class ProjectPage extends StatelessWidget {
  final int id;

  const ProjectPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) => ProjectLoader(
        key: const Key('page-project'),
        id: id,
        builder: (context, detail, palette) => _ProjectView(detail: detail, palette: palette),
      );
}

enum _Retune { params, boards }

class _ProjectView extends ConsumerStatefulWidget {
  final ProjectDetail detail;
  final Palette palette;

  const _ProjectView({required this.detail, required this.palette});

  @override
  ConsumerState<_ProjectView> createState() => _ProjectViewState();
}

class _ProjectViewState extends ConsumerState<_ProjectView> {
  bool _opening = false;

  Future<void> _retune(_Retune kind) async {
    final info = widget.detail.info;
    final warning = regenerateWarning(hasEdits: info.hasManualEdits, hasProgress: !info.progress.isEmpty);
    if (warning != null) {
      final go = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: warning.text.ink.f15.mk,
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: '取消'.text.mk),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: '继续'.text.mk),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    setState(() => _opening = true);
    try {
      await ref.read(draftProvider.notifier).open(info.id);
    } catch (_) {
      // Source image missing or unreadable, or the row is damaged.
      if (!mounted) return;
      setState(() => _opening = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: '这个作品打不开了'.text.mk));
      return;
    }
    if (!mounted) return;
    setState(() => _opening = false);
    context.push('/create/generate');
    if (kind == _Retune.boards) context.push('/create/size?from=generate');
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.detail, info = d.info;
    final s = ref.watch(settingsProvider).valueOrNull ?? AppSettings.defaults;
    final tally = projectTally(d.grid, info.progress);
    return Scaffold(
      appBar: AppBar(
        title: info.name.text.f18.medium.mk,
        actions: [
          IconButton(
            key: const Key('export'),
            tooltip: '导出',
            icon: const Icon(Icons.ios_share),
            onPressed: () => Debouncer.instance.doubleClickCheck(() => context.push('/projects/${info.id}/export')),
          ),
          PopupMenuButton<_Retune>(
            key: const Key('project-menu'),
            enabled: !_opening,
            onSelected: _retune,
            itemBuilder: (_) => [
              PopupMenuItem(value: _Retune.params, child: '调整参数'.text.mk),
              PopupMenuItem(value: _Retune.boards, child: '修改板型/块数'.text.mk),
            ],
          ),
        ],
      ),
      body: ContentWidth(child: column.crossStretch.children([
        column.crossStart.ph16.pt12.spacing4.children([
          formatBoardSummary(
            board: info.board,
            cols: info.cols,
            rows: info.rows,
            pitchMm: s.pitchMm,
            shrinkPct: s.shrinkPct,
          ).text.ink.f15.mk,
          '共 ${formatThousands(tally.total)} 颗 · 已拼 ${percentOf(tally)}%'.text.inkSub.f14.mk,
        ]),
        gridview.croAxisCount(info.cols).ratio100.spacing8.p16.expanded.dataBuilder<String>(
              info.layout.boardIds,
              (context, i, board) => _BoardTile(
                key: ValueKey(board),
                detail: d,
                palette: widget.palette,
                board: board,
                onTap: () => context.push('/projects/${info.id}/board/$board'),
              ),
            ),
      ])),
      bottomNavigationBar: SafeArea(
        child: row.ph(barInset(context)).pv8.spacing12.children([
          container.expanded.child(OutlinedButton(
            key: const Key('usage'),
            onPressed: () => Debouncer.instance.doubleClickCheck(() => context.push('/projects/${info.id}/usage')),
            child: '用量'.text.mk,
          )),
          container.expanded.child(FilledButton(
            key: const Key('edit-pattern'),
            onPressed: () => Debouncer.instance.doubleClickCheck(() => context.push('/projects/${info.id}/edit')),
            child: '编辑图纸'.text.mk,
          )),
        ]),
      ),
    );
  }
}

/// One board's beads (placed ones faded) with its id and progress badge.
class _BoardTile extends StatefulWidget {
  final ProjectDetail detail;
  final Palette palette;
  final String board;
  final VoidCallback onTap;

  const _BoardTile({super.key, required this.detail, required this.palette, required this.board, required this.onTap});

  @override
  State<_BoardTile> createState() => _BoardTileState();
}

class _BoardTileState extends State<_BoardTile> {
  ui.Image? _image;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void didUpdateWidget(_BoardTile old) {
    super.didUpdateWidget(old);
    if (!identical(old.detail, widget.detail) || !identical(old.palette, widget.palette) || old.board != widget.board) {
      _render();
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  void _render() {
    final generation = ++_generation;
    final d = widget.detail, board = widget.board;
    final raster = regionToRaster(d.grid, widget.palette, d.info.layout.rectOf(board),
        placed: (local) => d.info.progress.isPlaced(board, local));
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

  @override
  Widget build(BuildContext context) {
    final t = boardTally(widget.detail.grid, widget.detail.info.progress, widget.board);
    final badge = t.total == 0 ? '空' : (t.placed == t.total ? '✓' : '${percentOf(t)}%');
    return container.key(Key('board-${widget.board}')).card.rounded8.border1.borderDivider.child(
          stack.children([
            positioned.l4.t4.r4.b4.child(RawImage(
              image: _image,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
            )),
            positioned.l4.t4.child(container.bg.rounded4.ph4.child(widget.board.text.ink.f12.bold.mk)),
            positioned.r4.b4.child(container.bg.rounded4.ph4.child(badge.text.ink.f12.mk)),
          ]),
        ).click(onTap: widget.onTap);
  }
}
