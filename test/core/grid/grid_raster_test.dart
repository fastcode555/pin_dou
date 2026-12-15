import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/grid/grid_raster.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cells become cellPx blocks, empty cells transparent', () {
    final palette = Palette('t', 'T', 2.6, [PaletteColor('A1', 'a', 0xFF102030)]);
    final g = BeadGrid(2, 1, 't')..set(0, 0, 1);
    final r = gridToRaster(g, palette, cellPx: 2);
    expect((r.width, r.height), (4, 2));
    for (final (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
      final i = (y * 4 + x) * 4;
      expect(r.pixels.sublist(i, i + 4), [0x10, 0x20, 0x30, 255], reason: '($x,$y)');
    }
    for (final (x, y) in [(2, 0), (3, 0), (2, 1), (3, 1)]) {
      final i = (y * 4 + x) * 4;
      expect(r.pixels.sublist(i, i + 4), [0, 0, 0, 0], reason: '($x,$y)');
    }
  });

  test('default cellPx is 1', () {
    final palette = Palette('t', 'T', 2.6, [PaletteColor('A1', 'a', 0xFF102030)]);
    final r = gridToRaster(BeadGrid(3, 2, 't'), palette);
    expect((r.width, r.height), (3, 2));
  });
}
