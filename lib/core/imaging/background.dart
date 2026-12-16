import 'dart:math' as math;
import 'dart:typed_data';

import 'raster.dart';

// Background removal works on alpha masks: one byte per pixel, 0 = removed, 255 = kept.
// Pixels whose own alpha is below 128 already count as background: fills may pass
// through them (and remove them), but they never decide the background color.

/// Mask that keeps every pixel.
Uint8List fullMask(int width, int height) => Uint8List(width * height)..fillRange(0, width * height, 255);

/// Main color of the opaque border pixels as 0xFFRRGGBB: the most common 4-bit-per-channel
/// bucket, then the most common exact color inside it. Null when fewer than half of the border
/// pixels are opaque: on a sticker with a transparent frame the few opaque ones are the subject
/// touching the edge, not a background.
int? guessBackground(RgbaImage img) {
  final px = img.pixels;
  final border = _borderIndices(img.width, img.height);
  final buckets = Uint32List(4096);
  var opaque = 0;
  for (final i in border) {
    if (px[i * 4 + 3] < 128) continue;
    opaque++;
    buckets[_bucket(px, i)]++;
  }
  if (opaque == 0 || opaque * 2 < border.length) return null;
  var best = 0;
  for (var b = 1; b < buckets.length; b++) {
    if (buckets[b] > buckets[best]) best = b;
  }
  final counts = <int, int>{};
  for (final i in border) {
    if (px[i * 4 + 3] < 128 || _bucket(px, i) != best) continue;
    final rgb = (px[i * 4] << 16) | (px[i * 4 + 1] << 8) | px[i * 4 + 2];
    counts[rgb] = (counts[rgb] ?? 0) + 1;
  }
  var color = 0, most = 0;
  counts.forEach((rgb, n) {
    if (n > most) (color, most) = (rgb, n);
  });
  return 0xFF000000 | color;
}

/// Largest RGB distance a tolerance of 0..100 admits (100 admits every color).
double toleranceDistance(int tolerance) => tolerance * 4.42;

/// Removes the background touching the border: a 4-connected fill from the border pixels
/// within [tolerance] of [guessBackground] (and from transparent ones) through pixels within
/// it. Without a background color only the transparent pixels joined to the border go.
/// Returns a new mask; [mask] is not changed.
Uint8List removeSolidBackground(RgbaImage img, Uint8List mask, {required int tolerance}) {
  _checkMask(mask, img.width, img.height);
  return _fill(img, mask, _borderIndices(img.width, img.height), guessBackground(img), tolerance);
}

/// Magic wand: the same fill, from pixel ([x], [y]) and with its color. A transparent pixel
/// removes the transparent area it belongs to; a point outside the image changes nothing.
Uint8List removeRegionAt(RgbaImage img, Uint8List mask, int x, int y, {required int tolerance}) {
  _checkMask(mask, img.width, img.height);
  if (x < 0 || y < 0 || x >= img.width || y >= img.height) return Uint8List.fromList(mask);
  final i = y * img.width + x, px = img.pixels;
  final color = px[i * 4 + 3] < 128 ? null : 0xFF000000 | (px[i * 4] << 16) | (px[i * 4 + 1] << 8) | px[i * 4 + 2];
  return _fill(img, mask, [i], color, tolerance);
}

/// Brush along the polyline [points], in image coordinates where pixel (x, y) covers
/// [x, x+1) × [y, y+1): pixels whose centre lies within [radius] of it become 0 ([erase])
/// or 255. Returns a new mask.
Uint8List brushMask(Uint8List mask, int width, int height, List<(double, double)> points, double radius,
    {required bool erase}) {
  _checkMask(mask, width, height);
  final out = Uint8List.fromList(mask);
  if (points.isEmpty || width == 0 || height == 0) return out;
  final value = erase ? 0 : 255, r2 = radius * radius;
  for (var s = 0; s < math.max(1, points.length - 1); s++) {
    final (ax, ay) = points[s];
    final (bx, by) = points[math.min(s + 1, points.length - 1)];
    final x0 = math.max(0, (math.min(ax, bx) - radius - 0.5).ceil());
    final x1 = math.min(width - 1, (math.max(ax, bx) + radius - 0.5).floor());
    final y0 = math.max(0, (math.min(ay, by) - radius - 0.5).ceil());
    final y1 = math.min(height - 1, (math.max(ay, by) + radius - 0.5).floor());
    final dx = bx - ax, dy = by - ay, len2 = dx * dx + dy * dy;
    for (var y = y0; y <= y1; y++) {
      final cy = y + 0.5;
      for (var x = x0; x <= x1; x++) {
        final cx = x + 0.5;
        final t = len2 == 0 ? 0.0 : (((cx - ax) * dx + (cy - ay) * dy) / len2).clamp(0.0, 1.0);
        final ex = cx - (ax + t * dx), ey = cy - (ay + t * dy);
        if (ex * ex + ey * ey <= r2) out[y * width + x] = value;
      }
    }
  }
  return out;
}

/// Bilinear resize with pixel centres aligned and edges clamped.
Uint8List resizeMask(Uint8List mask, int width, int height, int toWidth, int toHeight) {
  _checkMask(mask, width, height);
  final out = Uint8List(toWidth * toHeight);
  if (width == 0 || height == 0) return out;
  final sx = width / toWidth, sy = height / toHeight;
  for (var ty = 0; ty < toHeight; ty++) {
    final fy = ((ty + 0.5) * sy - 0.5).clamp(0.0, height - 1.0);
    final y0 = fy.floor(), y1 = math.min(y0 + 1, height - 1), wy = fy - y0;
    for (var tx = 0; tx < toWidth; tx++) {
      final fx = ((tx + 0.5) * sx - 0.5).clamp(0.0, width - 1.0);
      final x0 = fx.floor(), x1 = math.min(x0 + 1, width - 1), wx = fx - x0;
      final top = mask[y0 * width + x0] * (1 - wx) + mask[y0 * width + x1] * wx;
      final bottom = mask[y1 * width + x0] * (1 - wx) + mask[y1 * width + x1] * wx;
      out[ty * toWidth + tx] = (top * (1 - wy) + bottom * wy).round().clamp(0, 255);
    }
  }
  return out;
}

/// Share of pixels the mask keeps (value ≥ 128).
double keptFraction(Uint8List mask) {
  if (mask.isEmpty) return 0;
  var kept = 0;
  for (final v in mask) {
    if (v >= 128) kept++;
  }
  return kept / mask.length;
}

/// 4-connected fill from [seeds] through transparent pixels and pixels within [tolerance]
/// of [color] (none when null); every pixel reached becomes 0 in a copy of [mask].
Uint8List _fill(RgbaImage img, Uint8List mask, Iterable<int> seeds, int? color, int tolerance) {
  final w = img.width, h = img.height, px = img.pixels;
  final out = Uint8List.fromList(mask);
  final limit = toleranceDistance(tolerance), limit2 = limit * limit;
  final r0 = color == null ? 0 : (color >> 16) & 0xFF, g0 = color == null ? 0 : (color >> 8) & 0xFF;
  final b0 = color == null ? 0 : color & 0xFF;
  bool accepts(int i) {
    if (px[i * 4 + 3] < 128) return true;
    if (color == null) return false;
    final dr = px[i * 4] - r0, dg = px[i * 4 + 1] - g0, db = px[i * 4 + 2] - b0;
    return dr * dr + dg * dg + db * db <= limit2;
  }

  final visited = Uint8List(w * h);
  final stack = <int>[];
  void visit(int i) {
    if (visited[i] != 0 || !accepts(i)) return;
    visited[i] = 1;
    stack.add(i);
  }

  for (final s in seeds) {
    visit(s);
  }
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    out[i] = 0;
    final x = i % w;
    if (x > 0) visit(i - 1);
    if (x < w - 1) visit(i + 1);
    if (i >= w) visit(i - w);
    if (i + w < w * h) visit(i + w);
  }
  return out;
}

/// Indices of the border pixels, each once.
List<int> _borderIndices(int w, int h) {
  if (w == 0 || h == 0) return const [];
  return [
    for (var x = 0; x < w; x++) x,
    if (h > 1)
      for (var x = 0; x < w; x++) (h - 1) * w + x,
    for (var y = 1; y < h - 1; y++) ...[y * w, if (w > 1) y * w + w - 1],
  ];
}

int _bucket(Uint8List px, int i) => ((px[i * 4] >> 4) << 8) | ((px[i * 4 + 1] >> 4) << 4) | (px[i * 4 + 2] >> 4);

void _checkMask(Uint8List mask, int width, int height) {
  if (mask.length != width * height) throw ArgumentError('mask.length ${mask.length} != $width*$height');
}
