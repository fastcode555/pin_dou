import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../common/adaptive.dart';
import '../../app/providers.dart';
import '../../data/project_store.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/name_dialog.dart';
import 'project_card.dart';

class ProjectsPage extends ConsumerWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull ?? AppSettings.defaults;
    return Scaffold(
      key: const Key('page-projects'),
      appBar: AppBar(title: '我的作品'.text.f18.medium.mk),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-project'),
        onPressed: () => Debouncer.instance.doubleClickCheck(() => context.push('/create/import')),
        icon: const Icon(Icons.add),
        label: '新建'.text.mk,
      ),
      body: projects.when(
        data: (list) => list.isEmpty
            ? container.center.child(column.min.spacing12.children([
                '还没有作品'.text.inkSub.f14.mk,
                FilledButton(
                  onPressed: () => Debouncer.instance.doubleClickCheck(() => context.push('/create/import')),
                  child: '从一张图片开始'.text.mk,
                ),
              ]))
            : gridview.croAxisCount(projectGridColumns(MediaQuery.sizeOf(context).width)).ratio75.p16.crossSpacing12.mainSpacing12
                .dataBuilder<ProjectSummary>(
                list,
                (context, index, item) => ProjectCard(
                  key: ValueKey(item.id),
                  project: item,
                  settings: settings,
                  onTap: () => context.push('/projects/${item.id}'),
                  onMore: () => _showActions(context, ref, item),
                ),
              ),
        loading: () => const SizedBox.shrink(),
        error: (e, _) => container.center.child('加载失败：$e'.text.danger.f14.mk),
      ),
    );
  }

  Future<void> _showActions(BuildContext context, WidgetRef ref, ProjectSummary p) async {
    final store = ref.read(projectStoreProvider);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: column.children([
          for (final a in const ['重命名', '复制', '删除'])
            ListTile(
              title: a.text.f16.mk,
              onTap: () => Navigator.pop(context, a),
            ),
        ]),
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
          builder: (context) => AlertDialog(
            content: '删除「${p.name}」？此操作不可恢复。'.text.ink.f15.mk,
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: '取消'.text.mk),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: '删除'.text.danger.mk),
            ],
          ),
        );
        if (ok == true) await store.delete(p.id);
    }
  }

  Future<void> _rename(BuildContext context, ProjectStore store, ProjectSummary p) =>
      showNameDialog(context, title: '重命名', initial: p.name, onSubmit: (n) => store.rename(p.id, n));
}
