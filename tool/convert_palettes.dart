// Converts upstream palette data into this app's palette format.
//
// Source: https://github.com/HansBug/pindou-color-data
// Commit: 178dafbc9e77d3de556550dbd058270200129186
// License: MIT (see tool/palette_src/LICENSE); keep the copyright notice in
// the app's About page.
//
// Run: dart run tool/convert_palettes.dart
import 'dart:convert';
import 'dart:io';

const _targets = [
  (src: 'mard-221-alfonse-doudou.json', id: 'mard-221', name: 'MARD 221'),
  (src: 'mard-291-github.json', id: 'mard-291', name: 'MARD 291'),
];

final _hex6 = RegExp(r'^#[0-9a-fA-F]{6}$');

void main() {
  Directory('assets/palettes').createSync(recursive: true);
  for (final t in _targets) {
    final src = jsonDecode(File('tool/palette_src/${t.src}').readAsStringSync())
        as Map<String, dynamic>;
    final colors = <Map<String, String>>[];
    for (final c in (src['colors'] as List).cast<Map<String, dynamic>>()) {
      final hex = c['hex'] as String;
      if (c['unidentified'] == true || !_hex6.hasMatch(hex)) continue;
      final code = c['code'] as String;
      colors.add({'code': code, 'name': code, 'hex': hex.toUpperCase()});
    }
    final out = {'id': t.id, 'name': t.name, 'beadSize': 2.6, 'colors': colors};
    File('assets/palettes/${t.id}.json')
        .writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(out)}\n');
    stdout.writeln('${t.id}: ${colors.length} colors');
  }
}
