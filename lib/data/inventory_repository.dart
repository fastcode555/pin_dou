import 'package:drift/drift.dart';

import 'db/app_database.dart';

class InventoryEntry {
  final String code;
  final bool owned;

  /// null = owned without counting.
  final int? count;

  const InventoryEntry(this.code, this.owned, this.count);
}

/// Which beads the user owns, kept separately per palette.
class InventoryRepository {
  final AppDatabase db;

  InventoryRepository(this.db);

  Stream<Map<String, InventoryEntry>> watch(String paletteId) =>
      (db.select(db.inventoryItems)..where((t) => t.paletteId.equals(paletteId)))
          .watch()
          .map((rows) => {
                for (final r in rows) r.code: InventoryEntry(r.code, r.owned, r.count),
              });

  Future<void> setOwned(String paletteId, String code, bool owned) => db
      .into(db.inventoryItems)
      .insertOnConflictUpdate(InventoryItemsCompanion.insert(
          paletteId: paletteId, code: code, owned: owned, count: const Value(null)));

  Future<void> setCount(String paletteId, String code, int? count) async {
    if (count != null && count < 0) {
      throw ArgumentError.value(count, 'count', '请输入 0 或正整数');
    }
    await db.into(db.inventoryItems).insertOnConflictUpdate(
        InventoryItemsCompanion.insert(
            paletteId: paletteId, code: code, owned: true, count: Value(count)));
  }

  Future<Set<String>> ownedCodes(String paletteId) async {
    final rows = await (db.select(db.inventoryItems)
          ..where((t) => t.paletteId.equals(paletteId) & t.owned.equals(true)))
        .get();
    return {for (final r in rows) r.code};
  }
}
