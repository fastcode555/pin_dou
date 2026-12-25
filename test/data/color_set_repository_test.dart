import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/color_set.dart';
import 'package:pin_dou/data/app_flags.dart';
import 'package:pin_dou/data/color_set_repository.dart';
import 'package:pin_dou/data/db/app_database.dart';

void main() {
  late AppDatabase db;
  late ColorSetRepository repo;
  late AppFlags flags;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ColorSetRepository(db);
    flags = AppFlags(db);
  });
  tearDown(() => db.close());

  test('create, save and delete color sets; ids are never reused', () async {
    expect(await repo.all(), isEmpty);
    final a = await repo.create(name: '大盒', paletteId: 'mard-221', codes: ['A1']);
    final b = await repo.create(name: '小盒', paletteId: 'mard-291', codes: ['B2', 'C3']);
    expect(b, greaterThan(a));
    await repo.save(const ColorSet(id: 1, name: '大盒子', paletteId: 'mard-221', codes: ['A1', 'A2']));
    expect((await repo.all()).map((s) => (s.name, s.codes.length)), [('大盒子', 2), ('小盒', 2)]);
    await repo.delete(b);
    final c = await repo.create(name: '新盒', paletteId: 'mard-221', codes: const []);
    expect(c, greaterThan(b), reason: 'a project may still point at the deleted id');
    expect((await repo.all()).map((s) => s.id), [a, c]);
  });

  test('watch follows changes', () async {
    final seen = <int>[];
    final sub = repo.watch().listen((sets) => seen.add(sets.length));
    await pumpEventQueue();
    await repo.create(name: '大盒', paletteId: 'mard-221', codes: ['A1']);
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [0, 1]);
  });

  test('the 48 are put in a set once, and made the default for new works', () async {
    await seedColorSets(repo: repo, flags: flags);
    final sets = await repo.all();
    expect(sets.single.name, '我的 48 色');
    expect(sets.single.paletteId, 'mard-221');
    expect(sets.single.codes, myFortyEightCodes);
    expect(await flags.read(kLastColorSetId), '${sets.single.id}');

    await repo.delete(sets.single.id);
    await seedColorSets(repo: repo, flags: flags);
    expect(await repo.all(), isEmpty, reason: 'a deleted set does not come back');
  });
}
