import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import 'project_loader.dart';

/// Beads needed per color, for the whole project or one board.
class UsagePage extends StatelessWidget {
  final int projectId;

  const UsagePage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) => ProjectLoader(
        key: const Key('page-usage'),
        id: projectId,
        builder: (context, detail, palette) => Scaffold(
          appBar: AppBar(title: '用量'.text.f18.medium.mk),
          body: container.mk,
        ),
      );
}
