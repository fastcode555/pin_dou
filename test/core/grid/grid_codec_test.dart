import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/grid/grid_codec.dart';

void main() {
  test('round trip', () {
    final g = BeadGrid(3, 2, 'mard-221')
      ..set(0, 0, 1)
      ..set(2, 1, 291);
    final d = decodeGrid(encodeGrid(g));
    expect((d.width, d.height, d.paletteId), (3, 2, 'mard-221'));
    expect(d.cells, g.cells);
  });

  test('header layout', () {
    final b = encodeGrid(BeadGrid(3, 2, 'ab'));
    expect(ascii.decode(b.sublist(0, 4)), 'PDG1');
    expect(b.length, 4 + 2 + 2 + 1 + 2 + 3 * 2 * 2);
  });

  test('rejects bad magic and truncated data', () {
    final b = encodeGrid(BeadGrid(2, 2, 'x'));
    expect(() => decodeGrid(Uint8List.fromList([...b]..[0] = 0x58)),
        throwsFormatException);
    expect(() => decodeGrid(b.sublist(0, b.length - 1)), throwsFormatException);
    expect(() => decodeGrid(Uint8List.fromList([...b, 0])), throwsFormatException);
    expect(() => decodeGrid(Uint8List(3)), throwsFormatException);
  });
}
