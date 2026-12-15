import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../project/project_loader.dart';

/// F8: beading one board, marking beads as they are placed.
class BeadModePage extends StatelessWidget {
  final int projectId;
  final String board;

  const BeadModePage({super.key, required this.projectId, required this.board});

  @override
  Widget build(BuildContext context) => ProjectLoader(
        key: const Key('page-bead'),
        id: projectId,
        builder: (context, detail, palette) => Scaffold(
          appBar: AppBar(title: board.text.f18.medium.mk),
          body: container.mk,
        ),
      );
}
