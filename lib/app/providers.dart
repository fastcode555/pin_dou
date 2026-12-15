import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/color/palette.dart';
import '../core/imaging/generation.dart';
import '../data/color_override_repository.dart';
import '../data/db/app_database.dart';
import '../data/inventory_repository.dart';
import '../data/palette_repository.dart';
import '../data/project_store.dart';
import '../data/settings_repository.dart';
import '../features/generate/isolate_generator.dart';

/// App documents directory; overridden in main() and in tests.
final storageRootProvider = Provider<Directory>((ref) => throw UnimplementedError());

/// Opened database; overridden in main() and in tests.
final appDatabaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());

final projectStoreProvider = Provider<ProjectStore>(
    (ref) => ProjectStore(ref.watch(appDatabaseProvider), ref.watch(storageRootProvider)));

final projectsProvider = StreamProvider<List<ProjectSummary>>(
    (ref) => ref.watch(projectStoreProvider).watchAll());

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
