import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/data/color_override_repository.dart';
import 'package:pin_dou/data/db/app_database.dart';

void main() {
  late AppDatabase db;
  late ColorOverrideRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ColorOverrideRepository(db);
  });
  tearDown(() => db.close());

  test('set normalizes and clear removes', () async {
    await repo.set('mard-221', 'A25', 'ffd785');
    expect(await repo.watch('mard-221').first, {'A25': '#FFD785'});
    expect(await repo.watch('mard-291').first, isEmpty);
    await repo.clear('mard-221', 'A25');
    expect(await repo.watch('mard-221').first, isEmpty);
  });

  test('set replaces previous value', () async {
    await repo.set('mard-221', 'A25', '#FFD785');
    await repo.set('mard-221', 'A25', '#fdf785');
    expect(await repo.watch('mard-221').first, {'A25': '#FDF785'});
  });

  test('invalid hex rejected', () async {
    expect(() => repo.set('mard-221', 'A1', '#12'), throwsFormatException);
    expect(await repo.watch('mard-221').first, isEmpty);
  });
}
