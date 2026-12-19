import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../features/common/adaptive.dart';
import '../features/common/candy/bead_logo.dart';
import '../features/common/candy/pegboard_background.dart';
import '../res/colours.dart';
import '../res/tailwind_ext.dart';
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
      return PegboardBackground(
        child: Scaffold(
          body: row.crossStretch.children([
            NavigationRail(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _go,
              labelType: NavigationRailLabelType.all,
              leading: container.pt8.pb12.child(const BeadLogo(size: 28)),
              destinations: [
                for (final t in _tabs) NavigationRailDestination(icon: Icon(t.icon), label: t.label.text.mk),
              ],
            ),
            const VerticalDivider(width: 1),
            container.expanded.child(shell),
          ]),
        ),
      );
    }
    return PegboardBackground(
      child: Scaffold(
        body: shell,
        bottomNavigationBar: SafeArea(
          top: false,
          child: container.ph16.pt4.pb12.child(
            container.card.rounded28.shadow(const [BoxShadow(color: Colours.cardEdge, offset: Offset(0, 4))]).child(
                  // The pill already keeps clear of the system bars; the bar's own safe-area padding (the status
                  // bar's included) would only add empty space inside it.
                  MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    removeBottom: true,
                    child: NavigationBar(
                      height: 64,
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      indicatorColor: Colors.transparent,
                      selectedIndex: shell.currentIndex,
                      onDestinationSelected: _go,
                      destinations: [
                        for (final t in _tabs)
                          NavigationDestination(
                            icon: Icon(t.icon),
                            selectedIcon: row.min.spacing4.children([
                              container.key(const Key('nav-bead')).brandSoft.rounded4.s8.mk,
                              Icon(t.icon, color: Colours.brandText),
                            ]),
                            label: t.label,
                          ),
                      ],
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
  }
}
