import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../res/tailwind_ext.dart';

/// Shown when a create-flow page is reached without a draft (e.g. after the
/// app was killed and the route restored).
class NoDraftView extends StatelessWidget {
  const NoDraftView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: container.center.child(column.min.spacing12.children([
          '没有正在新建的作品'.text.inkSub.f14.mk,
          FilledButton(onPressed: () => context.go('/projects'), child: '回到作品列表'.text.mk),
        ])),
      );
}
