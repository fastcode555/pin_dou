import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/core/imaging/pipeline.dart';
import 'package:pin_dou/core/imaging/raster.dart';

import 'test_images.dart';

final mard = Palette.fromJson(
    jsonDecode(File('assets/palettes/mard-221.json').readAsStringSync())
        as Map<String, dynamic>);

/// 64x64: left half red, right half blue, white 16x16 block in the middle.
RgbaImage testPicture() => img(64, 64, [
      for (var y = 0; y < 64; y++)
        for (var x = 0; x < 64; x++)
          (x >= 24 && x < 40 && y >= 24 && y < 40)
              ? white
              : (x < 32 ? red : blue),
    ]);

PipelineInput input(RgbaImage src, ProcessParams params,
        {int w = 13, int h = 13, List<int>? owned}) =>
    PipelineInput(
      source: src,
      composition: const Composition(),
      gridWidth: w,
      gridHeight: h,
      palette: mard,
      params: params,
      ownedIndices: owned,
    );

void main() {
  final cartoon = ProcessParams.forPreset(Preset.cartoon);

  test('produces grid of requested size with palette colors', () {
    final g = Pipeline().run(input(testPicture(), cartoon));
    expect(g.width, 13);
    expect(g.height, 13);
    expect(g.paletteId, 'mard-221');
    expect(g.filledCount, 169);
    expect(g.usedIndices.length, greaterThanOrEqualTo(2));
  });

  test('deterministic', () {
    final portrait = ProcessParams.forPreset(Preset.portrait);
    final a = Pipeline().run(input(synthetic(200, 150), portrait, w: 52, h: 52));
    final b = Pipeline().run(input(synthetic(200, 150), portrait, w: 52, h: 52));
    expect(a.cells, b.cells);
  });

  test('changing colorCount reuses preprocessing', () {
    final p = Pipeline();
    final src = testPicture();
    p.run(input(src, cartoon));
    p.run(input(src, cartoon.copyWith(colorCount: 8)));
    expect(p.preprocessRuns, 1);
    p.run(input(src, cartoon.copyWith(colorCount: 8, contrast: 20)));
    expect(p.preprocessRuns, 2);
  });

  test('fully transparent source gives empty grid', () {
    final g = Pipeline().run(input(RgbaImage.blank(64, 64),
        ProcessParams.forPreset(Preset.portrait)));
    expect(g.filledCount, 0);
  });

  test('onlyOwned uses only owned colors', () {
    const owned = 10;
    final g = Pipeline().run(input(testPicture(),
        cartoon.copyWith(onlyOwned: true), owned: [owned]));
    expect(g.usedIndices, {owned});
  });

  test('onlyOwned without inventory throws', () {
    expect(
        () => Pipeline()
            .run(input(testPicture(), cartoon.copyWith(onlyOwned: true))),
        throwsArgumentError);
    expect(
        () => Pipeline().run(input(
            testPicture(), cartoon.copyWith(onlyOwned: true),
            owned: const [])),
        throwsArgumentError);
  });

  test('grid larger than 312 throws', () {
    expect(() => Pipeline().run(input(testPicture(), cartoon, w: 313)),
        throwsArgumentError);
    expect(() => Pipeline().run(input(testPicture(), cartoon, h: 0)),
        throwsArgumentError);
  });

  test('outline and orphan cleanup run for portrait', () {
    final g = Pipeline().run(input(testPicture(),
        ProcessParams.forPreset(Preset.portrait)));
    expect(g.filledCount, 169);
  });

  test('workScaleFor', () {
    expect(workScaleFor(104, 104), 4);
    expect(workScaleFor(312, 312), 4);
    expect(workScaleFor(312, 52), 4);
    expect(workScaleFor(13, 13), 4);
  });
}
