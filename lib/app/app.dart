import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../res/colours.dart';

class PinDouApp extends StatelessWidget {
  final GoRouter router;

  const PinDouApp({super.key, required this.router});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '拼豆图纸',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colours.brand),
        scaffoldBackgroundColor: Colours.bg,
        useMaterial3: true,
      ),
      builder: (context, child) {
        Tailwind.instance.init(context);
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
