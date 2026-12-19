import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../data/project_store.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/adaptive.dart';
import '../common/candy/bead_heart.dart';
import '../common/candy/bead_logo.dart';
import '../common/candy/candy_button.dart';
import '../common/candy/candy_card.dart';
import '../common/candy/candy_dialog.dart';
import '../common/candy/candy_group.dart';
import '../common/name_dialog.dart';
import 'project_card.dart';
import '../../platform/platform_caps.dart';
import '../import/image_drop.dart';

class ProjectsPage extends ConsumerWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    final samples = ref.watch(sampleIdsProvider).valueOrNull ?? const <int>{};
    final settings = ref.watch(settingsProvider).valueOrNull ?? AppSettings.defaults;
    return Scaffold(
      key: const Key('page-projects'),
      appBar: AppBar(
        title: row.spacing10.children([const BeadLogo(size: 26), '我的作品'.text.ink.f20.bold.mk]),
      ),
      // Desktop: a picture dropped here starts a new work, as if picked on the import page.
      body: ImageDropZone(
        enabled: ref.watch(platformCapsProvider).isDesktop,
        onImage: (file) => context.push('/create/import', extra: file),
        onRejected: () => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: onlyImagesMessage.text.mk)),
        child: projects.when(
          data: (list) {
            // Only the user's own works count: with nothing but samples the page still invites a first one.
            final empty = list.every((p) => samples.contains(p.id));
            final newWork = CandyButton(
              key: const Key('new-project'),
              expand: true,
              onPressed: () => Debouncer.instance.doubleClickCheck(() => context.push('/create/import')),
              child: '✦ 从一张图片开始 ＋'.text.mk,
            );
            final items = [
              // Phone-wide, not stretched across a desktop window.
              if (empty && isWide(context))
                container.centerLeft.child(container.maxW(520).child(_EmptyCard(button: newWork)))
              else if (empty)
                _EmptyCard(button: newWork)
              else if (isWide(context))
                container.centerLeft.child(container.maxW(420).child(newWork))
              else
                newWork,
              if (empty && list.isNotEmpty) container.pt20.child('先玩玩示例作品 ↓'.text.inkSub.f13.bold.mk),
              if (list.isNotEmpty)
                gridview.croAxisCount(projectGridColumns(MediaQuery.sizeOf(context).width)).ratio75.pt16.pb4
                    .crossSpacing14.mainSpacing16.shrinkWrap.neverScroll
                    .dataBuilder<ProjectSummary>(
                  list,
                  (context, index, item) => ProjectCard(
                    key: ValueKey(item.id),
                    project: item,
                    settings: settings,
                    isSample: samples.contains(item.id),
                    onTap: () => context.push('/projects/${item.id}'),
                    onMore: () => _showActions(context, ref, item),
                  ),
                ),
            ];
            return listview.ph16.pt4.pb24.dataBuilder<Widget>(items, (_, __, w) => w);
          },
          loading: () => const SizedBox.shrink(),
          error: (e, _) => container.center.child('加载失败：$e'.text.danger.f14.mk),
        ),
      ),
    );
  }

  Future<void> _showActions(BuildContext context, WidgetRef ref, ProjectSummary p) async {
    final store = ref.read(projectStoreProvider);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: container.ph16.pb16.child(CandyGroup(children: [
          for (final (a, icon) in const [
            ('重命名', Icons.edit_outlined),
            ('复制', Icons.copy_outlined),
            ('删除', Icons.delete_outline),
          ])
            ListTile(
              leading: a == '删除' ? icon.icon.danger.s22.mk : icon.icon.inkSub.s22.mk,
              title: a == '删除' ? a.text.danger.f16.bold.mk : a.text.ink.f16.bold.mk,
              onTap: () => Navigator.pop(context, a),
            ),
        ])),
      ),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case '重命名':
        await _rename(context, store, p);
      case '复制':
        await store.duplicate(p.id);
      case '删除':
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => CandyDialog(
            title: '删除作品',
            content: '删除「${p.name}」？此操作不可恢复。'.text.ink.f15.center.mk,
            actions: [
              CandyButton(
                  style: CandyButtonStyle.secondary,
                  onPressed: () => Navigator.pop(context, false),
                  child: '取消'.text.mk),
              CandyButton(
                  style: CandyButtonStyle.danger, onPressed: () => Navigator.pop(context, true), child: '删除'.text.mk),
            ],
          ),
        );
        if (ok == true) await store.delete(p.id);
    }
  }

  Future<void> _rename(BuildContext context, ProjectStore store, ProjectSummary p) =>
      showNameDialog(context, title: '重命名', initial: p.name, onSubmit: (n) => store.rename(p.id, n));
}

/// The heart card shown until the user has a work of their own.
class _EmptyCard extends StatelessWidget {
  final Widget button;

  const _EmptyCard({required this.button});

  @override
  Widget build(BuildContext context) => CandyCard(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: column.spacing10.children([
          const BeadHeart(size: 160),
          '还没有作品，拼一颗心试试？'.text.ink.f18.bold.center.mk,
          '选一张喜欢的图片，自动变成能直接照着拼的图纸'.text.inkSub.f13.center.mk,
          container.pt6.child(button),
        ]),
      );
}
