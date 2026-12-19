import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/data/app_flags.dart';
import 'package:pin_dou/data/db/app_database.dart';

void main() {
  late AppDatabase db;
  late AppFlags flags;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    flags = AppFlags(db);
  });
  tearDown(() => db.close());

  test('reads null when unset, then what was written', () async {
    expect(await flags.read(kThumbStyle), isNull);
    await flags.write(kThumbStyle, '2');
    expect(await flags.read(kThumbStyle), '2');
    await flags.write(kThumbStyle, '3');
    expect(await flags.read(kThumbStyle), '3');
  });

  test('watch follows writes', () async {
    final seen = <String?>[];
    final sub = flags.watch(kSampleProjectIds).listen(seen.add);
    await pumpEventQueue();
    await flags.write(kSampleProjectIds, '1,2');
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [null, '1,2']);
  });
}
