import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../data/project_store.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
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
        onPressed: () => context.push('/create/import'),
        icon: const Icon(Icons.add),
        label: '新建'.text.mk,
      ),
      body: projects.when(
        data: (list) => list.isEmpty
            ? container.center.child(column.min.spacing12.children([
                '还没有作品'.text.inkSub.f14.mk,
                FilledButton(
                  onPressed: () => context.push('/create/import'),
                  child: '从一张图片开始'.text.mk,
                ),
              ]))
            : gridview.crossAxisCount2.ratio75.p16.crossSpacing12.mainSpacing12
                .dataBuilder<ProjectSummary>(
                list,
                (context, index, item) => ProjectCard(
                  key: ValueKey(item.id),
                  project: item,
                  settings: settings,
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
      showDialog<void>(
        context: context,
        builder: (context) => _RenameDialog(initial: p.name, onSubmit: (n) => store.rename(p.id, n)),
      );
}

class _RenameDialog extends StatefulWidget {
  final String initial;
  final Future<void> Function(String name) onSubmit;

  const _RenameDialog({required this.initial, required this.onSubmit});

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      await widget.onSubmit(_controller.text);
      if (mounted) Navigator.pop(context);
    } on ArgumentError {
      setState(() => _error = '名称不能为空，且不超过 40 个字');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: '重命名'.text.f18.medium.mk,
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(errorText: _error),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: '取消'.text.mk),
        TextButton(onPressed: _submit, child: '确定'.text.brand.mk),
      ],
    );
  }
}
