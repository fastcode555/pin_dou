import 'dart:convert';

import 'palette.dart';

/// A named choice of colors out of one bundled palette, e.g. the beads in one box: a pattern made with it
/// uses only these colors, but still records the palette's own codes.
class ColorSet {
  final int id;
  final String name;
  final String paletteId;

  /// Bead codes of [paletteId], as the user entered them; unknown codes are kept but never used.
  final List<String> codes;

  const ColorSet({required this.id, required this.name, required this.paletteId, required this.codes});

  /// Indices of [codes] in [palette], in palette order.
  List<int> indicesIn(Palette palette) {
    final wanted = codes.toSet();
    return [
      for (var i = 0; i < palette.colors.length; i++)
        if (wanted.contains(palette.colors[i].code)) i,
    ];
  }

  ColorSet copyWith({String? name, String? paletteId, List<String>? codes}) => ColorSet(
      id: id, name: name ?? this.name, paletteId: paletteId ?? this.paletteId, codes: codes ?? this.codes);

  @override
  bool operator ==(Object other) =>
      other is ColorSet &&
      other.id == id &&
      other.name == name &&
      other.paletteId == paletteId &&
      _sameList(other.codes, codes);

  @override
  int get hashCode => Object.hash(id, name, paletteId, Object.hashAll(codes));
}

bool _sameList(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Codes typed or pasted by the user: split on spaces, commas (also full-width), semicolons and new lines,
/// upper-cased, each kept once in the order first seen.
List<String> parseBeadCodes(String text) {
  final seen = <String>{};
  return [
    for (final part in text.split(RegExp(r'[\s,，;；、]+')))
      if (part.isNotEmpty && seen.add(part.toUpperCase())) part.toUpperCase(),
  ];
}

String colorSetsToJson(List<ColorSet> sets) => jsonEncode([
      for (final s in sets) {'id': s.id, 'name': s.name, 'paletteId': s.paletteId, 'codes': s.codes},
    ]);

/// Reads [colorSetsToJson]'s output; anything unreadable gives no sets rather than a crash.
List<ColorSet> colorSetsFromJson(String? json) {
  if (json == null) return const [];
  try {
    return [
      for (final e in (jsonDecode(json) as List).cast<Map<String, dynamic>>())
        ColorSet(
          id: e['id'] as int,
          name: e['name'] as String,
          paletteId: e['paletteId'] as String,
          codes: List<String>.from(e['codes'] as List),
        ),
    ];
  } on Object {
    return const [];
  }
}

/// The 48 MARD beads the user owns (read off their bottle caps), put in a set of their own on first launch.
const myFortyEightCodes = [
  'H1', 'H2', 'H3', 'H4', 'H5', 'H7', //
  'A4', 'A6', 'A7', 'A10', 'A11', 'A13', //
  'B3', 'B5', 'B8', 'B12', //
  'C2', 'C3', 'C5', 'C6', 'C7', 'C8', 'C10', 'C11', 'C13', //
  'D3', 'D6', 'D7', 'D9', 'D13', 'D15', 'D18', 'D19', 'D21', //
  'E2', 'E3', 'E4', 'E7', 'E8', //
  'F5', 'F8', 'F13', //
  'G1', 'G5', 'G7', 'G8', 'G9', 'G13',
];
