import 'db/app_database.dart';

/// Set once the sample works were created; they are never created again.
const kSamplesSeeded = 'samplesSeeded';

/// Ids of the sample works, comma separated, for their 「示例」 badge.
const kSampleProjectIds = 'sampleProjectIds';

/// Style the stored thumbnails were drawn in, see [kThumbStyleVersion].
const kThumbStyle = 'thumbStyle';

/// The current thumbnail style: '2' was beads up to 1248 px, '3' is beads at most 640 px.
const kThumbStyleVersion = '3';

/// Set once the user's 48 beads were put in a color set; it is never created again.
const kColorSetsSeeded = 'colorSetsSeeded';

/// The color set the last work was made with, the default for new works; unset for the whole palette.
const kLastColorSetId = 'lastColorSetId';

/// App-level markers kept in the settings table, next to (not part of) [AppSettings].
class AppFlags {
  final AppDatabase db;

  AppFlags(this.db);

  Future<String?> read(String key) async =>
      (await (db.select(db.settingsEntries)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Stream<String?> watch(String key) =>
      (db.select(db.settingsEntries)..where((t) => t.key.equals(key))).watchSingleOrNull().map((r) => r?.value);

  Future<void> write(String key, String value) =>
      db.into(db.settingsEntries).insertOnConflictUpdate(SettingsEntriesCompanion.insert(key: key, value: value));
}
