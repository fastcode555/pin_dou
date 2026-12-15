import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('page-settings'),
      appBar: AppBar(title: '设置'.text.f18.medium.mk),
    );
  }
}
