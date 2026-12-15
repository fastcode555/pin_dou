import 'package:pin_dou/core/color/palette.dart';
import 'package:pin_dou/core/grid/bead_grid.dart';
import 'package:pin_dou/core/grid/grid_raster.dart';
import 'package:pin_dou/core/imaging/raster.dart';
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

  test('placedArgb mixes a color three parts white', () {
    expect(placedArgb(0xFF000000), 0xFFBFBFBF);
    expect(placedArgb(0xFF102030), 0xFFC3C7CB);
    expect(placedArgb(0xFFFFFFFF), 0xFFFFFFFF);
  });

  group('regionToRaster', () {
    final palette = Palette('t', 'T', 2.6, [
      PaletteColor('A1', 'a', 0xFF102030),
      PaletteColor('A2', 'b', 0xFF405060),
    ]);
    List<int> px(RgbaImage r, int x, int y) {
      final i = (y * r.width + x) * 4;
      return r.pixels.sublist(i, i + 4);
    }

    int fade(int c) => (c + 3 * 255) ~/ 4;

    test('region raster crops one board', () {
      final g = BeadGrid(4, 2, 't')
        ..set(2, 0, 1)
        ..set(3, 1, 2)
        ..set(0, 0, 2);
      final r = regionToRaster(g, palette, const GridRect(2, 0, 2, 2));
      expect((r.width, r.height), (2, 2));
      expect(px(r, 0, 0), [0x10, 0x20, 0x30, 255]);
      expect(px(r, 1, 0), [0, 0, 0, 0]);
      expect(px(r, 1, 1), [0x40, 0x50, 0x60, 255]);
    });

    test('highlight dims every other color', () {
      final g = BeadGrid(3, 1, 't')
        ..set(0, 0, 1)
        ..set(1, 0, 2);
      // highlight is a palette index: 1 is A2.
      final r = regionToRaster(g, palette, const GridRect(0, 0, 3, 1), highlight: 1);
      expect(px(r, 0, 0), [0xE4, 0xE4, 0xE4, 255]);
      expect(px(r, 1, 0), [0x40, 0x50, 0x60, 255]);
      expect(px(r, 2, 0), [0, 0, 0, 0]);
      expect(dimmedArgb, 0xFFE4E4E4);
    });

    test('placed beads fade toward white', () {
      final g = BeadGrid(3, 1, 't')
        ..set(0, 0, 1)
        ..set(1, 0, 1);
      final r = regionToRaster(g, palette, const GridRect(0, 0, 3, 1), placed: (local) => local != 0);
      expect(px(r, 0, 0), [0x10, 0x20, 0x30, 255]);
      expect(px(r, 1, 0), [fade(0x10), fade(0x20), fade(0x30), 255]);
      expect(px(r, 2, 0), [0, 0, 0, 0]);
    });

    test('mirrored flips columns', () {
      final g = BeadGrid(3, 2, 't')
        ..set(0, 0, 1)
        ..set(1, 1, 2);
      final r = regionToRaster(g, palette, const GridRect(0, 0, 3, 2),
          mirrored: true, placed: (local) => local == 0);
      // The placed bead keeps its own (unmirrored) local index.
      expect(px(r, 2, 0), [fade(0x10), fade(0x20), fade(0x30), 255]);
      expect(px(r, 0, 0), [0, 0, 0, 0]);
      expect(px(r, 1, 1), [0x40, 0x50, 0x60, 255]);
    });
  });
}
