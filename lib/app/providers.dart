import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/color/color_set.dart';
import '../core/color/palette.dart';
import '../core/grid/bead_grid.dart';
import '../core/imaging/generation.dart';
import '../data/app_flags.dart';
import '../data/color_override_repository.dart';
import '../data/color_set_repository.dart';
import '../data/db/app_database.dart';
import '../data/inventory_repository.dart';
import '../data/palette_repository.dart';
import '../data/project_store.dart';
import '../data/settings_repository.dart';
import '../features/common/thumbnail_migration.dart';
import '../features/generate/isolate_generator.dart';
import '../features/samples/sample_seeder.dart';

/// App documents directory; overridden in main() and in tests.
final storageRootProvider = Provider<Directory>((ref) => throw UnimplementedError());

/// Opened database; overridden in main() and in tests.
final appDatabaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());

final projectStoreProvider = Provider<ProjectStore>(
    (ref) => ProjectStore(ref.watch(appDatabaseProvider), ref.watch(storageRootProvider)));

final projectsProvider = StreamProvider<List<ProjectSummary>>(
    (ref) => ref.watch(projectStoreProvider).watchAll());

/// A project with its pattern, following changes; null once deleted. The
/// grid file is read again only when the project's updatedAt moves (marking
/// progress does not move it). Fails when the grid does not fit the boards.
final projectDetailProvider = StreamProvider.autoDispose.family<ProjectDetail?, int>((ref, id) {
  final store = ref.watch(projectStoreProvider);
  DateTime? loadedAt;
  BeadGrid? grid;
  return store.watchInfo(id).asyncMap((info) async {
    if (info == null) return null;
    var g = grid;
    if (g == null || info.updatedAt != loadedAt) {
      g = grid = await store.loadGrid(id);
      loadedAt = info.updatedAt;
    }
    if (g.width != info.layout.gridWidth || g.height != info.layout.gridHeight) {
      throw StateError('grid ${g.width}×${g.height} does not fit ${info.cols}×${info.rows} boards');
    }
    return ProjectDetail(info, g);
  });
});

final inventoryRepositoryProvider =
    Provider<InventoryRepository>((ref) => InventoryRepository(ref.watch(appDatabaseProvider)));

final settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) => SettingsRepository(ref.watch(appDatabaseProvider)));

final colorOverrideRepositoryProvider = Provider<ColorOverrideRepository>(
    (ref) => ColorOverrideRepository(ref.watch(appDatabaseProvider)));

final settingsProvider =
    StreamProvider<AppSettings>((ref) => ref.watch(settingsRepositoryProvider).watch());

final inventoryProvider = StreamProvider.family<Map<String, InventoryEntry>, String>(
    (ref, paletteId) => ref.watch(inventoryRepositoryProvider).watch(paletteId));

final colorOverridesProvider = StreamProvider.family<Map<String, String>, String>(
    (ref, paletteId) => ref.watch(colorOverrideRepositoryProvider).watch(paletteId));

final paletteRepositoryProvider =
    Provider<PaletteRepository>((ref) => PaletteRepository(rootBundle));

/// Bundled palette as shipped, without corrections.
final basePaletteProvider = FutureProvider.family<Palette, String>(
    (ref, id) => ref.watch(paletteRepositoryProvider).loadBase(id));

/// Bundled palette with the user's color corrections applied.
final paletteProvider = FutureProvider.family<Palette, String>((ref, id) async {
  final base = await ref.watch(basePaletteProvider(id).future);
  final overrides = await ref.watch(colorOverridesProvider(id).future);
  return base.withOverrides(overrides);
});

/// Background pipeline runner shared by generate pages (each keeps it alive
/// while open; the isolate goes when the last one closes). Tests override it
/// with a [DirectGridGenerator].
final gridGeneratorProvider = Provider.autoDispose<GridGenerator>((ref) {
  final g = IsolateGridGenerator();
  ref.onDispose(g.dispose);
  return g;
});

final appFlagsProvider = Provider<AppFlags>((ref) => AppFlags(ref.watch(appDatabaseProvider)));

final colorSetRepositoryProvider =
    Provider<ColorSetRepository>((ref) => ColorSetRepository(ref.watch(appDatabaseProvider)));

/// The user's color sets, in the order they were made.
final colorSetsProvider = StreamProvider<List<ColorSet>>((ref) => ref.watch(colorSetRepositoryProvider).watch());

/// Ids of the sample works, from [kSampleProjectIds].
final sampleIdsProvider = StreamProvider<Set<int>>((ref) => ref
    .watch(appFlagsProvider)
    .watch(kSampleProjectIds)
    .map((v) => {for (final s in (v ?? '').split(',')) if (int.tryParse(s.trim()) case final id?) id}));

/// Work started once after the first frame: on a first launch, putting the user's 48 beads in a color
/// set and creating the sample works, then redrawing old thumbnails as beads. Tests override it
/// with a no-op unless they ask for it.
final startupTasksProvider = Provider<Future<void> Function()>((ref) => () async {
      await seedColorSets(repo: ref.read(colorSetRepositoryProvider), flags: ref.read(appFlagsProvider));
      await seedSamples(
        store: ref.read(projectStoreProvider),
        bundle: rootBundle,
        palette: (id) => ref.read(paletteProvider(id).future),
        flags: ref.read(appFlagsProvider),
      );
      await migrateThumbnails(
        store: ref.read(projectStoreProvider),
        palette: (id) => ref.read(paletteProvider(id).future),
        flags: ref.read(appFlagsProvider),
      );
    });
