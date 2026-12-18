import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/boards/board_layout.dart';
import 'package:pin_dou/core/boards/print_plan.dart';
import 'package:pin_dou/data/db/app_database.dart';
import 'package:pin_dou/data/settings_repository.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  test('defaults when empty', () async {
    expect(await repo.watch().first, AppSettings.defaults);
    expect(AppSettings.defaults.defaultPaletteId, 'mard-221');
    expect(AppSettings.defaults.defaultBoard, BoardType.pegs52);
    expect(AppSettings.defaults.pitchMm, 2.6);
    expect(AppSettings.defaults.shrinkPct, 2.5);
    expect(AppSettings.defaults.paper, Paper.a4);
    expect(AppSettings.defaults.rulerNumbering, RulerNumbering.perBoard);
  });

  test('save and reload', () async {
    final s = AppSettings.defaults.copyWith(
        pitchMm: 2.55, paper: Paper.a3, defaultBoard: BoardType.pegs104, defaultPaletteId: 'mard-291', shrinkPct: 3,
        rulerNumbering: RulerNumbering.continuous);
    await repo.save(s);
    expect(await repo.watch().first, s);
  });

  test('corrupt values fall back to defaults', () async {
    await db.into(db.settingsEntries).insertOnConflictUpdate(
        SettingsEntriesCompanion.insert(key: 'pitchMm', value: 'abc'));
    await db.into(db.settingsEntries).insertOnConflictUpdate(
        SettingsEntriesCompanion.insert(key: 'defaultBoard', value: '99'));
    final s = await repo.watch().first;
    expect(s.pitchMm, 2.6);
    expect(s.defaultBoard, BoardType.pegs52);
  });

  test('unknown numbering falls back to per board', () async {
    await db.into(db.settingsEntries).insertOnConflictUpdate(
        SettingsEntriesCompanion.insert(key: 'rulerNumbering', value: 'zigzag'));
    expect((await repo.watch().first).rulerNumbering, RulerNumbering.perBoard);
  });

  test('out of range rejected and old value kept', () async {
    await repo.save(AppSettings.defaults.copyWith(pitchMm: 2.5));
    for (final bad in [
      AppSettings.defaults.copyWith(pitchMm: 1.9),
      AppSettings.defaults.copyWith(pitchMm: 3.3),
      AppSettings.defaults.copyWith(shrinkPct: -1),
      AppSettings.defaults.copyWith(shrinkPct: 11),
      AppSettings.defaults.copyWith(defaultPaletteId: 'x'),
    ]) {
      expect(() => repo.save(bad), throwsArgumentError);
    }
    expect((await repo.watch().first).pitchMm, 2.5);
  });

  test('range bounds are inclusive', () async {
    await repo.save(AppSettings.defaults.copyWith(pitchMm: 2.0, shrinkPct: 0));
    await repo.save(AppSettings.defaults.copyWith(pitchMm: 3.2, shrinkPct: 10));
    expect((await repo.watch().first).pitchMm, 3.2);
  });

  test('pitchFromMeasured52', () {
    expect(pitchFromMeasured52(132.6), closeTo(2.6, 1e-9));
  });
}
