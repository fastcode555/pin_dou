@Tags(['perf'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/core/imaging/pipeline.dart';

import 'test_images.dart';

void main() {
  final mard = Palette.fromJson(
      jsonDecode(File('assets/palettes/mard-221.json').readAsStringSync())
          as Map<String, dynamic>);
  final src = synthetic(1200, 1200);

  int timeMs(int grid) {
    final sw = Stopwatch()..start();
    Pipeline().run(PipelineInput(
      source: src,
      composition: const Composition(),
      gridWidth: grid,
      gridHeight: grid,
      palette: mard,
      params: ProcessParams.forPreset(Preset.portrait),
    ));
    return sw.elapsedMilliseconds;
  }

  test('104x104 portrait under 1s', () {
    final ms = timeMs(104);
    printOnFailure('104x104: ${ms}ms');
    expect(ms, lessThan(1000));
  });

  test('312x312 portrait under 3s', () {
    final ms = timeMs(312);
    printOnFailure('312x312: ${ms}ms');
    expect(ms, lessThan(3000));
  });
}
