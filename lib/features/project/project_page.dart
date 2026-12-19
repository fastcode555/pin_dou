import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/boards/progress.dart';
import '../../core/color/palette.dart';
import '../../data/project_store.dart';
import '../../data/settings_repository.dart';
import '../../res/colours.dart';
import '../../res/tailwind_ext.dart';
import '../common/adaptive.dart';
import '../common/candy/bead_art.dart';
import '../common/candy/candy_button.dart';
import '../common/candy/candy_card.dart';
import '../common/candy/candy_dialog.dart';
import '../common/format.dart';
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
        builder: (context) => CandyDialog(
          content: warning.text.ink.f15.mk,
          actions: [
            CandyButton(
                style: CandyButtonStyle.secondary, onPressed: () => Navigator.pop(context, false), child: '取消'.text.mk),
            CandyButton(
                style: CandyButtonStyle.primary, onPressed: () => Navigator.pop(context, true), child: '继续'.text.mk),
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
        title: info.name.text.f18.bold.mk,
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
          ).text.ink.f15.bold.mk,
          '共 ${formatThousands(tally.total)} 颗 · 已拼 ${percentOf(tally)}%'.text.inkSub.f14.mk,
        ]),
        gridview.croAxisCount(info.cols).ratio100.spacing10.p16.expanded.dataBuilder<String>(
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
          container.expanded.child(CandyButton(
            key: const Key('usage'),
            expand: true,
            style: CandyButtonStyle.secondary,
            onPressed: () => Debouncer.instance.doubleClickCheck(() => context.push('/projects/${info.id}/usage')),
            child: '用量'.text.mk,
          )),
          container.expanded.child(CandyButton(
            key: const Key('edit-pattern'),
            expand: true,
            onPressed: () => Debouncer.instance.doubleClickCheck(() => context.push('/projects/${info.id}/edit')),
            child: '编辑图纸'.text.mk,
          )),
        ]),
      ),
    );
  }
}

/// One board's beads (placed ones faded) on a small candy card, with its id and progress badge.
class _BoardTile extends StatelessWidget {
  final ProjectDetail detail;
  final Palette palette;
  final String board;
  final VoidCallback onTap;

  const _BoardTile({super.key, required this.detail, required this.palette, required this.board, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final progress = detail.info.progress;
    final t = boardTally(detail.grid, progress, board);
    final done = t.total > 0 && t.placed == t.total;
    final badge = t.total == 0 ? '空' : (done ? '✓' : '${percentOf(t)}%');
    return CandyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(6),
      child: container.key(Key('board-$board')).child(stack.children([
        positioned.l0.t0.r0.b0.child(container.center.child(BeadArtView(
          grid: detail.grid,
          palette: palette,
          region: detail.info.layout.rectOf(board),
          placed: (local) => progress.isPlaced(board, local),
          placedKey: progress.boardKey(board),
        ))),
        positioned.l2.t2.child(container.ink.rounded8.ph6.pv2.child(board.text.white.f12.bold.pixel.mk)),
        positioned.r2.b2.child(
          container.color(done ? Colours.candyMint : Colours.card).rounded8.border1.borderCardEdge.ph6.pv2
              .child(badge.text.ink.f12.bold.mk),
        ),
      ])),
    );
  }
}
