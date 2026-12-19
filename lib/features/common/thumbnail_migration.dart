import 'package:flutter/foundation.dart';

import '../../core/color/palette.dart';
import '../../data/app_flags.dart';
import '../../data/project_store.dart';
import 'thumbnail.dart';

/// Redraws every stored thumbnail as beads, once: projects saved before the
/// candy look have square-pixel thumbnails. A project that cannot be read is
/// skipped; the style is marked done either way.
Future<void> migrateThumbnails({
  required ProjectStore store,
  required Future<Palette> Function(String id) palette,
  required AppFlags flags,
}) async {
  if (await flags.read(kThumbStyle) == '2') return;
  for (final p in await store.watchAll().first) {
    try {
      final grid = await store.loadGrid(p.id);
      await store.writeThumbnail(p.id, await thumbnailPng(grid, await palette(p.paletteId)));
    } catch (e) {
      debugPrint('thumbnail of project ${p.id} not redrawn: $e');
    }
  }
  await flags.write(kThumbStyle, '2');
}
