import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../res/candy_theme.dart';

class PinDouApp extends StatelessWidget {
  final GoRouter router;

  const PinDouApp({super.key, required this.router});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '拼豆图纸',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      // A Chinese-only app: system widgets (tooltips, pickers, text menus) match.
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildCandyTheme(),
      builder: (context, child) {
        Tailwind.instance.init(context);
        // Pages without an app bar (the tabs) get dark status bar icons too.
        return AnnotatedRegion<SystemUiOverlayStyle>(value: candyOverlayStyle, child: child ?? const SizedBox.shrink());
      },
    );
  }
}
