import 'package:drift/drift.dart';

import '../core/color/color_set.dart';
import 'app_flags.dart';
import 'db/app_database.dart';

const _setsKey = 'colorSets';
const _nextIdKey = 'colorSetNextId';

/// The user's color sets, kept as one JSON entry in the settings table (a handful of small lists; no table of
/// their own needed). Ids grow and are never reused: a saved project may still name a deleted set.
class ColorSetRepository {
  final AppDatabase db;

  ColorSetRepository(this.db);

  SimpleSelectStatement<$SettingsEntriesTable, SettingsEntry> _entry(String key) =>
      db.select(db.settingsEntries)..where((t) => t.key.equals(key));

  Future<void> _put(String key, String value) =>
      db.into(db.settingsEntries).insertOnConflictUpdate(SettingsEntriesCompanion.insert(key: key, value: value));

  Stream<List<ColorSet>> watch() => _entry(_setsKey).watchSingleOrNull().map((r) => colorSetsFromJson(r?.value));

  Future<List<ColorSet>> all() async => colorSetsFromJson((await _entry(_setsKey).getSingleOrNull())?.value);

  Future<void> _change(List<ColorSet> Function(List<ColorSet> sets) f) =>
      db.transaction(() async => _put(_setsKey, colorSetsToJson(f(await all()))));

  /// Adds a set and returns its id.
  Future<int> create({required String name, required String paletteId, required List<String> codes}) =>
      db.transaction(() async {
        final sets = await all();
        final stored = int.tryParse((await _entry(_nextIdKey).getSingleOrNull())?.value ?? '') ?? 1;
        final id = [stored, for (final s in sets) s.id + 1].reduce((a, b) => a > b ? a : b);
        final set = ColorSet(id: id, name: name, paletteId: paletteId, codes: codes);
        await _put(_setsKey, colorSetsToJson([...sets, set]));
        await _put(_nextIdKey, '${id + 1}');
        return id;
      });

  /// Replaces the set with [set]'s id.
  Future<void> save(ColorSet set) => _change((sets) => [for (final s in sets) s.id == set.id ? set : s]);

  Future<void> delete(int id) => _change((sets) => [for (final s in sets) if (s.id != id) s]);
}

/// Puts the user's 48 beads in a color set on first launch, once, and makes it the default for new works;
/// deleted, it does not come back.
Future<void> seedColorSets({required ColorSetRepository repo, required AppFlags flags}) async {
  if (await flags.read(kColorSetsSeeded) != null) return;
  final id = await repo.create(name: '我的 48 色', paletteId: 'mard-221', codes: myFortyEightCodes);
  await flags.write(kLastColorSetId, '$id');
  await flags.write(kColorSetsSeeded, '1');
}
