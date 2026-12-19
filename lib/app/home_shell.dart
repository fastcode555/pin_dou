import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../features/common/adaptive.dart';
import 'providers.dart';

/// The three tabs: a bottom bar on a phone, a side rail in a wide window.
class HomeShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell shell;

  const HomeShell({super.key, required this.shell});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  StatefulNavigationShell get shell => widget.shell;

  @override
  void initState() {
    super.initState();
    // Once per launch, after the first frame so it never delays the home page.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(startupTasksProvider)();
    });
  }

  void _go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

  static const _tabs = [
    (icon: Icons.grid_view, label: '作品'),
    (icon: Icons.inventory_2_outlined, label: '库存'),
    (icon: Icons.settings_outlined, label: '设置'),
  ];

  @override
  Widget build(BuildContext context) {
    if (isWide(context)) {
      return Scaffold(
        body: row.crossStretch.children([
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _go,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final t in _tabs) NavigationRailDestination(icon: Icon(t.icon), label: t.label.text.mk),
            ],
          ),
          const VerticalDivider(width: 1),
          container.expanded.child(shell),
        ]),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _go,
        destinations: [
          for (final t in _tabs) NavigationDestination(icon: Icon(t.icon), label: t.label),
        ],
      ),
    );
  }
}
