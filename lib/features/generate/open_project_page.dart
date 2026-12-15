import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../res/tailwind_ext.dart';
import '../create/draft.dart';

/// Loads a saved project into the draft, then hands over to the generate page.
class OpenProjectPage extends ConsumerStatefulWidget {
  final int id;

  const OpenProjectPage({super.key, required this.id});

  @override
  ConsumerState<OpenProjectPage> createState() => _OpenProjectPageState();
}

class _OpenProjectPageState extends ConsumerState<OpenProjectPage> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      await ref.read(draftProvider.notifier).open(widget.id);
    } catch (_) {
      // Deleted meanwhile, source image missing or unreadable.
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (mounted) context.pushReplacement('/create/generate');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: container.center.child(_failed
            ? column.min.spacing12.children([
                '这个作品打不开了'.text.inkSub.f14.mk,
                FilledButton(onPressed: () => context.pop(), child: '返回'.text.mk),
              ])
            : '正在打开…'.text.inkSub.f14.mk),
      );
}
