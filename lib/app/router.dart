import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/bead/bead_mode_page.dart';
import '../features/editor/editor_page.dart';
import '../features/export/export_page.dart';
import '../features/generate/generate_page.dart';
import '../features/generate/size_page.dart';
import '../features/import/background_page.dart';
import '../features/import/import_page.dart';
import '../features/inventory/inventory_page.dart';
import '../features/project/project_page.dart';
import '../features/project/usage_page.dart';
import '../features/projects/projects_page.dart';
import '../features/settings/about_page.dart';
import '../features/settings/color_overrides_page.dart';
import '../features/settings/settings_page.dart';
import 'home_shell.dart';

int _projectId(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '') ?? -1;

GoRouter buildRouter() {
  // Project pages cover the tab bar: they live on the root navigator.
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/projects',
    routes: [
      GoRoute(path: '/create/import', builder: (_, __) => const ImportPage()),
      GoRoute(path: '/create/background', builder: (_, __) => const BackgroundPage()),
      GoRoute(path: '/create/size', builder: (_, s) => SizePage(from: s.uri.queryParameters['from'])),
      GoRoute(path: '/create/generate', builder: (_, s) => GeneratePage(from: s.uri.queryParameters['from'])),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/projects',
              builder: (_, __) => const ProjectsPage(),
              routes: [
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: rootKey,
                  builder: (_, s) => ProjectPage(id: _projectId(s)),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      parentNavigatorKey: rootKey,
                      builder: (_, s) => EditorPage(projectId: _projectId(s)),
                    ),
                    GoRoute(
                      path: 'board/:board',
                      parentNavigatorKey: rootKey,
                      builder: (_, s) =>
                          BeadModePage(projectId: _projectId(s), board: s.pathParameters['board'] ?? ''),
                    ),
                    GoRoute(
                      path: 'usage',
                      parentNavigatorKey: rootKey,
                      builder: (_, s) => UsagePage(projectId: _projectId(s)),
                    ),
                    GoRoute(
                      path: 'export',
                      parentNavigatorKey: rootKey,
                      builder: (_, s) => ExportPage(projectId: _projectId(s)),
                    ),
                  ],
                ),
              ],
            ),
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
}
