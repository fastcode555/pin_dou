import 'package:drift/drift.dart';

import '../core/color/palette.dart';
import 'db/app_database.dart';

/// Per-palette hex corrections ("按实物修正色值").
class ColorOverrideRepository {
  final AppDatabase db;

  ColorOverrideRepository(this.db);

  Stream<Map<String, String>> watch(String paletteId) =>
      (db.select(db.colorOverrides)..where((t) => t.paletteId.equals(paletteId)))
          .watch()
          .map((rows) => {for (final r in rows) r.code: r.hex});

  /// Throws [FormatException] for anything but `#RRGGBB` / `RRGGBB`.
  Future<void> set(String paletteId, String code, String hex) async {
    final argb = parseHex(hex);
    final normalized =
        '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    await db.into(db.colorOverrides).insertOnConflictUpdate(
        ColorOverridesCompanion.insert(paletteId: paletteId, code: code, hex: normalized));
  }

  Future<void> clear(String paletteId, String code) => (db.delete(db.colorOverrides)
        ..where((t) => t.paletteId.equals(paletteId) & t.code.equals(code)))
      .go();
}
