import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/data/db/app_database.dart';
import 'package:pin_dou/data/inventory_repository.dart';

void main() {
  late AppDatabase db;
  late InventoryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = InventoryRepository(db);
  });
  tearDown(() => db.close());

  test('per-palette inventory', () async {
    await repo.setOwned('mard-221', 'A1', true);
    expect((await repo.watch('mard-291').first).containsKey('A1'), isFalse);
    expect(await repo.ownedCodes('mard-221'), {'A1'});
    expect(await repo.ownedCodes('mard-291'), isEmpty);
    final e = (await repo.watch('mard-221').first)['A1']!;
    expect((e.code, e.owned, e.count), ('A1', true, null));
  });

  test('setCount implies owned; unowning clears count', () async {
    await repo.setCount('mard-221', 'B2', 30);
    final e = (await repo.watch('mard-221').first)['B2']!;
    expect((e.owned, e.count), (true, 30));
    await repo.setOwned('mard-221', 'B2', false);
    final after = (await repo.watch('mard-221').first)['B2'];
    expect(after == null || (!after.owned && after.count == null), isTrue);
    expect(await repo.ownedCodes('mard-221'), isEmpty);
  });

  test('setCount null keeps owned without counting', () async {
    await repo.setCount('mard-221', 'C3', 12);
    await repo.setCount('mard-221', 'C3', null);
    final e = (await repo.watch('mard-221').first)['C3']!;
    expect((e.owned, e.count), (true, null));
  });

  test('negative count rejected', () async {
    expect(() => repo.setCount('mard-221', 'A1', -1), throwsArgumentError);
    expect(await repo.watch('mard-221').first, isEmpty);
  });
}
