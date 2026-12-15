import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/app/providers.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/progress.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';

import '../helpers/app_harness.dart';
import '../helpers/projects.dart';

void main() {
  late TestEnv env;
  late ProviderContainer c;

  setUp(() {
    env = TestEnv();
    c = env.container();
  });

  tearDown(() async {
    c.dispose();
    await env.dispose();
  });

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  test('project detail reloads the grid only when the project changes', () async {
    final id = await seedProject(env);
    final store = c.read(projectStoreProvider);
    final sub = c.listen(projectDetailProvider(id), (_, __) {});
    addTearDown(sub.close);
    final first = (await c.read(projectDetailProvider(id).future))!;
    expect(first.grid.at(0, 0), 1);
    expect(first.info.layout.gridWidth, 52);

    await store.saveProgress(id, BoardProgress(first.info.layout)..setPlaced('A1', 0, true));
    await until(() => sub.read().valueOrNull?.info.progress.isEmpty == false);
    final marked = sub.read().value!;
    expect(identical(marked.grid, first.grid), isTrue);

    final edited = first.grid.copy()..set(0, 0, 2);
    await store.saveEdits(id, grid: edited, thumbnailPng: realPng);
    await until(() => sub.read().valueOrNull?.info.hasManualEdits == true);
    final saved = sub.read().value!;
    expect(identical(saved.grid, first.grid), isFalse);
    expect(saved.grid.at(0, 0), 2);
    expect(saved.info.progress.isPlaced('A1', 0), isFalse);

    await store.delete(id);
    await until(() => sub.read().hasValue && sub.read().value == null);
    expect(sub.read().value, isNull);
  });

  test('project detail fails for a grid that does not fit its boards', () async {
    final id = await seedProject(env, grid: BeadGrid(10, 10, 'mard-221'));
    await expectLater(c.read(projectDetailProvider(id).future), throwsStateError);
  });

  test('project detail fails when the grid file is missing', () async {
    final id = await seedProject(env, board: BoardType.pegs52);
    final store = c.read(projectStoreProvider);
    for (final f in store.projectDir(id).listSync()) {
      if (f.path.endsWith('.bin')) f.deleteSync();
    }
    await expectLater(c.read(projectDetailProvider(id).future), throwsA(anything));
  });
}
