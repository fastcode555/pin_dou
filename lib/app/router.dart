import 'package:go_router/go_router.dart';

import '../features/generate/generate_page.dart';
import '../features/generate/open_project_page.dart';
import '../features/generate/size_page.dart';
import '../features/import/import_page.dart';
import '../features/inventory/inventory_page.dart';
import '../features/projects/projects_page.dart';
import '../features/settings/about_page.dart';
import '../features/settings/color_overrides_page.dart';
import '../features/settings/settings_page.dart';
import 'home_shell.dart';

GoRouter buildRouter() => GoRouter(
      initialLocation: '/projects',
      routes: [
        GoRoute(
            path: '/project/:id',
            builder: (_, s) => OpenProjectPage(id: int.tryParse(s.pathParameters['id'] ?? '') ?? -1)),
        GoRoute(path: '/create/import', builder: (_, __) => const ImportPage()),
        GoRoute(
            path: '/create/size', builder: (_, s) => SizePage(from: s.uri.queryParameters['from'])),
        GoRoute(
            path: '/create/generate',
            builder: (_, s) => GeneratePage(from: s.uri.queryParameters['from'])),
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
