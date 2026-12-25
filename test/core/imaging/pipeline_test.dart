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
        {int w = 13, int h = 13, List<int>? allowed}) =>
    PipelineInput(
      source: src,
      composition: const Composition(),
      gridWidth: w,
      gridHeight: h,
      palette: mard,
      params: params,
      allowedIndices: allowed,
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
        cartoon.copyWith(onlyOwned: true), allowed: [owned]));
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
            allowed: const [])),
        throwsArgumentError);
  });

  test('allowed colors restrict the pattern on their own, as a color set does', () {
    final g = Pipeline().run(input(testPicture(), cartoon, allowed: const [3, 10]));
    expect(g.usedIndices.difference({3, 10}), isEmpty);
    expect(() => Pipeline().run(input(testPicture(), cartoon, allowed: const [])), throwsArgumentError);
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

  test('small pixel-art source keeps its colors when cell edges do not align', () {
    // 20x20, 4 diagonal stripes of exact MARD colors → 104 cells (5.2 cells/px).
    final codes = ['A1', 'B5', 'C7', 'F5'];
    final colors = [
      for (final c in codes)
        () {
          final pc = mard.colors[mard.indexOfCode(c)];
          return [pc.r, pc.g, pc.b, 255];
        }(),
    ];
    final src = img(20, 20, [
      for (var y = 0; y < 20; y++)
        for (var x = 0; x < 20; x++) colors[((x + y) ~/ 5) % 4],
    ]);
    final g = Pipeline().run(input(src, cartoon, w: 104, h: 104));
    expect(g.usedIndices, {for (final c in codes) mard.indexOfCode(c)});
  });

  test('dithered output is not rewritten by orphan cleanup', () {
    final p = ProcessParams.forPreset(Preset.portrait).copyWith(dither: true);
    final src = synthetic(300, 300);
    final withCleanup = Pipeline().run(input(src, p, w: 52, h: 52));
    final noCleanup = Pipeline()
        .run(input(src, p.copyWith(orphanThreshold: 1), w: 52, h: 52));
    expect(withCleanup.cells, noCleanup.cells);
  });

  test('workScaleFor', () {
    expect(workScaleFor(104, 104), 4);
    expect(workScaleFor(312, 312), 4);
    expect(workScaleFor(312, 52), 4);
    expect(workScaleFor(13, 13), 4);
  });

  group('comic lines', () {
    // 416x416 skin tone with a 2-px dark line at x = 200..201: after the 4x work
    // scale it is 1 px of a 4-px cell (column 25 of 52).
    const skin = [245, 214, 180, 255], ink = [30, 20, 20, 255];
    final src = img(416, 416, [
      for (var y = 0; y < 416; y++)
        for (var x = 0; x < 416; x++) x == 200 || x == 201 ? ink : skin,
    ]);
    double lAt(grid, int x, int y) => mard.colors[grid.cells[y * 52 + x] - 1].lab.l;

    test('off: the thin line fades into a light color', () {
      final g = Pipeline().run(input(src, cartoon, w: 52, h: 52));
      expect(lAt(g, 25, 26), greaterThan(40));
    });

    test('on: the thin line becomes the darkest color, nothing else does', () {
      final g = Pipeline().run(input(src, cartoon.copyWith(comic: true), w: 52, h: 52));
      for (var y = 0; y < 52; y++) {
        expect(lAt(g, 25, y), lessThan(30), reason: 'row $y');
      }
      var dark = 0;
      for (final c in g.cells) {
        if (mard.colors[c - 1].lab.l < 30) dark++;
      }
      expect(dark, 52);
    });

    test('comic settings are part of the preprocessing cache', () {
      final p = Pipeline();
      p.run(input(testPicture(), cartoon));
      p.run(input(testPicture(), cartoon.copyWith(comic: true)));
      p.run(input(testPicture(), cartoon.copyWith(comic: true, comicStrength: 80)));
      p.run(input(testPicture(), cartoon.copyWith(comic: true, comicStrength: 80, majority: true)));
      expect(p.preprocessRuns, 4);
    });
  });
}
