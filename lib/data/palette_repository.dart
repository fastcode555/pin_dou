import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/color/palette.dart';

const paletteIds = ['mard-221', 'mard-291'];

/// Loads bundled palettes from `assets/palettes/<id>.json` (cached per id).
class PaletteRepository {
  final AssetBundle bundle;
  final Map<String, Future<Palette>> _cache = {};

  PaletteRepository(this.bundle);

  Future<Palette> loadBase(String id) {
    if (!paletteIds.contains(id)) {
      throw ArgumentError.value(id, 'id', 'unknown palette');
    }
    return _cache.putIfAbsent(id, () async {
      final json = jsonDecode(await bundle.loadString('assets/palettes/$id.json'));
      return Palette.fromJson(json as Map<String, dynamic>);
    });
  }
}
