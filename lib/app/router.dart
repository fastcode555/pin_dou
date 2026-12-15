import 'package:go_router/go_router.dart';

import '../features/inventory/inventory_page.dart';
import '../features/projects/projects_page.dart';
import '../features/settings/about_page.dart';
import '../features/settings/color_overrides_page.dart';
import '../features/settings/settings_page.dart';
import 'home_shell.dart';

GoRouter buildRouter() => GoRouter(
      initialLocation: '/projects',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => HomeShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/projects', builder: (_, __) => const ProjectsPage()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/inventory', builder: (_, __) => const InventoryPage()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/settings',
                builder: (_, __) => const SettingsPage(),
                routes: [
                  GoRoute(path: 'overrides', builder: (_, __) => const ColorOverridesPage()),
                  GoRoute(path: 'about', builder: (_, __) => const AboutPage()),
                ],
              ),
            ]),
          ],
        ),
      ],
    );
