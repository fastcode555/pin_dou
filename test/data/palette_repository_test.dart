import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/app/providers.dart';
import 'package:pin_dou/data/palette_repository.dart';

import '../helpers/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('paletteIds', () {
    expect(paletteIds, ['mard-221', 'mard-291']);
  });

  test('loads both palettes', () async {
    final repo = PaletteRepository(rootBundle);
    expect((await repo.loadBase('mard-221')).colors.length, 221);
    expect((await repo.loadBase('mard-291')).colors.length, 291);
    expect(() => repo.loadBase('x'), throwsArgumentError);
  });

  test('paletteProvider applies overrides of that palette only', () async {
    final env = TestEnv();
    addTearDown(env.dispose);
    final c = env.container();
    addTearDown(c.dispose);
    final overrides = c.read(colorOverrideRepositoryProvider);

    await overrides.set('mard-221', 'A1', '#000000');
    final p221 = await c.read(paletteProvider('mard-221').future);
    expect(p221.colors.first.argb, 0xFF000000);
    expect(p221.colors.first.lab.l, closeTo(0, 1e-6));
    final p291 = await c.read(paletteProvider('mard-291').future);
    expect(p291.colors.first.argb, 0xFFFAF5CD);

    await overrides.clear('mard-221', 'A1');
    c.invalidate(colorOverridesProvider('mard-221'));
    final restored = await c.read(paletteProvider('mard-221').future);
    expect(restored.colors.first.argb, 0xFFFAF5CD);
  });
}
