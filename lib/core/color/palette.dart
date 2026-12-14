import 'lab.dart';

final RegExp _hexPattern = RegExp(r'^#?([0-9a-fA-F]{6})$');

/// Parses `#RRGGBB` or `RRGGBB` (case-insensitive) into `0xFFRRGGBB`.
int parseHex(String hex) {
  final m = _hexPattern.firstMatch(hex.trim());
  if (m == null) throw FormatException('Invalid hex color', hex);
  return 0xFF000000 | int.parse(m.group(1)!, radix: 16);
}

class PaletteColor {
  final String code;
  final String name;
  final int argb;
  final Lab lab;

  PaletteColor(this.code, this.name, this.argb)
      : lab = rgbToLab((argb >> 16) & 0xFF, (argb >> 8) & 0xFF, argb & 0xFF);

  int get r => (argb >> 16) & 0xFF;
  int get g => (argb >> 8) & 0xFF;
  int get b => argb & 0xFF;
}

class Palette {
  final String id;
  final String name;
  final double beadSize;
  final List<PaletteColor> colors;

  Palette(this.id, this.name, this.beadSize, List<PaletteColor> colors)
      : colors = List.unmodifiable(colors);

  factory Palette.fromJson(Map<String, dynamic> json) {
    final colors = (json['colors'] as List).map((e) {
      final m = e as Map<String, dynamic>;
      final code = m['code'] as String;
      return PaletteColor(code, (m['name'] as String?) ?? code, parseHex(m['hex'] as String));
    }).toList();
    return Palette(json['id'] as String, json['name'] as String,
        (json['beadSize'] as num).toDouble(), colors);
  }

  int indexOfCode(String code) => colors.indexWhere((c) => c.code == code);

  /// Returns a new palette with hex values replaced per code; unknown codes are ignored.
  Palette withOverrides(Map<String, String> hexByCode) => Palette(
        id,
        name,
        beadSize,
        [
          for (final c in colors)
            hexByCode.containsKey(c.code)
                ? PaletteColor(c.code, c.name, parseHex(hexByCode[c.code]!))
                : c,
        ],
      );

  /// Indices (in palette order) of the given codes. Throws if none match.
  List<int> indicesOf(Set<String> codes) {
    final result = [
      for (var i = 0; i < colors.length; i++)
        if (codes.contains(colors[i].code)) i,
    ];
    if (result.isEmpty) throw ArgumentError('库存里没有该色卡的颜色');
    return result;
  }
}
