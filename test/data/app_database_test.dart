import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/data/db/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('schema version 1 and settings table usable', () async {
    expect(db.schemaVersion, 1);
    await db
        .into(db.settingsEntries)
        .insert(SettingsEntriesCompanion.insert(key: 'k', value: 'v'));
    expect((await db.select(db.settingsEntries).getSingle()).value, 'v');
  });

  test('inventory primary key is palette + code', () async {
    Future<void> put(String palette, int? count) => db
        .into(db.inventoryItems)
        .insertOnConflictUpdate(InventoryItemsCompanion.insert(
            paletteId: palette, code: 'A1', owned: true, count: Value(count)));
    await put('mard-221', null);
    await put('mard-291', null);
    await put('mard-221', 5);
    final rows = await db.select(db.inventoryItems).get();
    expect(rows.length, 2);
    expect(rows.firstWhere((r) => r.paletteId == 'mard-221').count, 5);
  });

  test('project defaults', () async {
    final now = DateTime(2026, 12, 15);
    final id = await db.into(db.projects).insert(ProjectsCompanion.insert(
          name: '小猫',
          createdAt: now,
          updatedAt: now,
          paletteId: 'mard-221',
          boardPegs: 52,
          cols: 1,
          rows: 1,
          paramsJson: '{}',
          compositionJson: '{}',
          sourceFile: 'source.png',
          gridFile: 'grid.bin',
          thumbnailFile: 'thumb.png',
        ));
    final row = await (db.select(db.projects)..where((t) => t.id.equals(id)))
        .getSingle();
    expect(row.hasManualEdits, isFalse);
    expect(row.progressJson, '{}');
    expect(row.maskFile, isNull);
  });

  test('color override primary key is palette + code', () async {
    Future<void> put(String hex) => db.into(db.colorOverrides).insertOnConflictUpdate(
        ColorOverridesCompanion.insert(paletteId: 'mard-221', code: 'A25', hex: hex));
    await put('#FFD785');
    await put('#FDF785');
    final rows = await db.select(db.colorOverrides).get();
    expect(rows.single.hex, '#FDF785');
  });
}
