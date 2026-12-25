import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../features/bead/bead_mode_page.dart';
import '../features/common/candy/pegboard_background.dart';
import '../features/editor/editor_page.dart';
import '../features/export/export_page.dart';
import '../features/generate/generate_page.dart';
import '../features/generate/size_page.dart';
import '../features/import/background_page.dart';
import '../features/import/import_page.dart';
import '../features/inventory/color_set_page.dart';
import '../features/inventory/inventory_page.dart';
import '../features/project/project_page.dart';
import '../features/project/usage_page.dart';
import '../features/projects/projects_page.dart';
import '../features/settings/about_page.dart';
import '../features/settings/color_overrides_page.dart';
import '../features/settings/settings_page.dart';
import 'home_shell.dart';

/// A page pushed over another: opaque, on the pegboard, so the one beneath
/// never shows through its transparent scaffold during the transition.
Widget _board(Widget page) => PegboardBackground(child: page);

int _projectId(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '') ?? -1;

GoRouter buildRouter() {
  // Project pages cover the tab bar: they live on the root navigator.
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/projects',
    routes: [
      // extra: a picture dropped onto the works tab (desktop), read as if it had been picked.
      GoRoute(
          path: '/create/import',
          builder: (_, s) => _board(ImportPage(dropped: s.extra is XFile ? s.extra! as XFile : null))),
      GoRoute(path: '/create/background', builder: (_, __) => _board(const BackgroundPage())),
      GoRoute(path: '/create/size', builder: (_, s) => _board(SizePage(from: s.uri.queryParameters['from']))),
      GoRoute(path: '/create/generate', builder: (_, s) => _board(GeneratePage(from: s.uri.queryParameters['from']))),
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
                  builder: (_, s) => _board(ProjectPage(id: _projectId(s))),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      parentNavigatorKey: rootKey,
                      builder: (_, s) => _board(EditorPage(projectId: _projectId(s))),
                    ),
                    GoRoute(
                      path: 'board/:board',
                      parentNavigatorKey: rootKey,
                      builder: (_, s) =>
                          _board(BeadModePage(projectId: _projectId(s), board: s.pathParameters['board'] ?? '')),
                    ),
                    GoRoute(
                      path: 'usage',
                      parentNavigatorKey: rootKey,
                      builder: (_, s) => _board(UsagePage(projectId: _projectId(s))),
                    ),
                    GoRoute(
                      path: 'export',
                      parentNavigatorKey: rootKey,
                      builder: (_, s) => _board(ExportPage(projectId: _projectId(s))),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/inventory',
              builder: (_, __) => const InventoryPage(),
              routes: [
                // 'new' or a color set id; covers the tab bar, as its save button sits at the bottom.
                GoRoute(
                  path: 'sets/:setId',
                  parentNavigatorKey: rootKey,
                  builder: (_, s) => _board(ColorSetPage(setId: int.tryParse(s.pathParameters['setId'] ?? ''))),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/settings',
              builder: (_, __) => const SettingsPage(),
              routes: [
                GoRoute(path: 'overrides', builder: (_, __) => _board(const ColorOverridesPage())),
                GoRoute(path: 'about', builder: (_, __) => _board(const AboutPage())),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
}
