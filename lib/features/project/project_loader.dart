import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/color/palette.dart';
import '../../data/project_store.dart';
import '../../res/tailwind_ext.dart';

/// Loads a saved project and its palette for a page. While loading it shows
/// 「正在打开…」; when the project is gone or cannot be read, an error with a
/// way back.
class ProjectLoader extends ConsumerWidget {
  final int id;
  final Widget Function(BuildContext context, ProjectDetail detail, Palette palette) builder;

  const ProjectLoader({super.key, required this.id, required this.builder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(projectDetailProvider(id));
    if (detail.hasError || (detail.hasValue && detail.value == null)) return const _Status(failed: true);
    final d = detail.valueOrNull;
    if (d == null) return const _Status(failed: false);
    final palette = ref.watch(paletteProvider(d.info.paletteId));
    if (palette.hasError) return const _Status(failed: true);
    final p = palette.valueOrNull;
    if (p == null) return const _Status(failed: false);
    return builder(context, d, p);
  }
}

class _Status extends StatelessWidget {
  final bool failed;

  const _Status({required this.failed});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: container.center.child(failed
            ? column.min.spacing12.children([
                '这个作品打不开了'.text.inkSub.f14.mk,
                FilledButton(
                  onPressed: () => context.canPop() ? context.pop() : context.go('/projects'),
                  child: '返回'.text.mk,
                ),
              ])
            : '正在打开…'.text.inkSub.f14.mk),
      );
}
