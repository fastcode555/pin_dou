// Builds the sample works' patterns from assets/samples/{owl,kitten}.png.
// Run from the repo root: fvm dart run tool/samples/make_samples.dart
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/grid_codec.dart';
import 'package:pin_dou/core/imaging/compose.dart';
import 'package:pin_dou/core/imaging/params.dart';
import 'package:pin_dou/core/imaging/pipeline.dart';
import 'package:pin_dou/core/imaging/raster.dart';

const _dir = 'assets/samples';
const _paletteId = 'mard-221';
const _pegs = 52;

const _samples = [
  (name: '猫头鹰', key: 'owl'),
  (name: '小猫', key: 'kitten'),
];

void main() {
  final palette =
      Palette.fromJson(jsonDecode(File('assets/palettes/$_paletteId.json').readAsStringSync()) as Map<String, dynamic>);
  final entries = <Map<String, Object>>[];
  for (final s in _samples) {
    final decoded = img.decodePng(File('$_dir/${s.key}.png').readAsBytesSync())!.convert(numChannels: 4);
    final source = RgbaImage(decoded.width, decoded.height, decoded.getBytes(order: img.ChannelOrder.rgba));
    final grid = Pipeline().run(PipelineInput(
      source: source,
      composition: const Composition(),
      gridWidth: _pegs,
      gridHeight: _pegs,
      palette: palette,
      params: ProcessParams.forPreset(Preset.cartoon),
    ));
    File('$_dir/${s.key}.grid').writeAsBytesSync(encodeGrid(grid));
    entries.add({
      'name': s.name,
      'source': '${s.key}.png',
      'grid': '${s.key}.grid',
      'paletteId': _paletteId,
      'boardPegs': _pegs,
      'cols': 1,
      'rows': 1,
    });
    stdout.writeln('${s.name}: ${grid.width}×${grid.height}');
  }
  File('$_dir/samples.json').writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(entries)}\n');
}
