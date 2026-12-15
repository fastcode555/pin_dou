import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('page-projects'),
      appBar: AppBar(title: '我的作品'.text.f18.medium.mk),
    );
  }
}
