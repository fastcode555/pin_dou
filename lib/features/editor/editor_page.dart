import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../project/project_loader.dart';

/// F6: hand-editing a saved pattern.
class EditorPage extends StatelessWidget {
  final int projectId;

  const EditorPage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) => ProjectLoader(
        key: const Key('page-editor'),
        id: projectId,
        builder: (context, detail, palette) => Scaffold(
          appBar: AppBar(title: '编辑图纸'.text.f18.medium.mk),
          body: container.mk,
        ),
      );
}
