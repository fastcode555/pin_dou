import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/generation.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/data/palette_repository.dart';
import 'package:pin_dou/features/generate/isolate_generator.dart';

import '../helpers/images.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('isolate result equals direct pipeline result', () async {
    final palette = await PaletteRepository(rootBundle).loadBase('mard-221');
    final source = quadImage(64, 64);
    GenerateRequest r(ProcessParams p) => GenerateRequest(
          source: source,
          composition: const Composition(),
          gridWidth: 52,
          gridHeight: 52,
          palette: palette,
          params: p,
        );
    final iso = IsolateGridGenerator();
    final direct = DirectGridGenerator();
    addTearDown(iso.dispose);
    final p1 = ProcessParams.forPreset(Preset.portrait);
    expect((await iso.generate(r(p1))).cells, (await direct.generate(r(p1))).cells);
    final p2 = p1.copyWith(colorCount: 8);
    expect((await iso.generate(r(p2))).cells, (await direct.generate(r(p2))).cells);
  });

  test('pipeline errors surface with the same message', () async {
    final palette = await PaletteRepository(rootBundle).loadBase('mard-221');
    final iso = IsolateGridGenerator();
    addTearDown(iso.dispose);
    final request = GenerateRequest(
      source: quadImage(8, 8),
      composition: const Composition(),
      gridWidth: 8,
      gridHeight: 8,
      palette: palette,
      params: ProcessParams.forPreset(Preset.cartoon).copyWith(onlyOwned: true),
      ownedIndices: const [],
    );
    await expectLater(
      iso.generate(request),
      throwsA(isA<ArgumentError>().having((e) => e.message, 'message', '库存里没有该色卡的颜色')),
    );
  });

  test('works again after dispose', () async {
    final palette = await PaletteRepository(rootBundle).loadBase('mard-221');
    final iso = IsolateGridGenerator();
    addTearDown(iso.dispose);
    final request = GenerateRequest(
      source: quadImage(8, 8),
      composition: const Composition(),
      gridWidth: 8,
      gridHeight: 8,
      palette: palette,
      params: ProcessParams.forPreset(Preset.cartoon),
    );
    final first = await iso.generate(request);
    await iso.dispose();
    expect((await iso.generate(request)).cells, first.cells);
  });
}
