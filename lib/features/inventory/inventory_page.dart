import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('page-inventory'),
      appBar: AppBar(title: '我的豆子'.text.f18.medium.mk),
    );
  }
}
