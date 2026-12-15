import 'dart:math' as math;
import 'dart:ui';

/// Where a grid of cells sits on screen: cell (x, y)'s top-left corner is at
/// `offset + Offset(x, y) * scale`, so [scale] is screen pixels per cell.
class ViewTransform {
  final double scale;
  final Offset offset;

  const ViewTransform(this.scale, this.offset);

  /// The whole of [cells] centred in [viewport], [padding] from its edges.
  static ViewTransform fit(Size cells, Size viewport, {double padding = 8}) {
    final w = math.max(1.0, viewport.width - 2 * padding);
    final h = math.max(1.0, viewport.height - 2 * padding);
    final scale = math.min(w / cells.width, h / cells.height);
    return ViewTransform(
      scale,
      Offset((viewport.width - cells.width * scale) / 2, (viewport.height - cells.height * scale) / 2),
    );
  }

  Offset toScene(Offset screen) => (screen - offset) / scale;

  Offset toScreen(Offset scene) => scene * scale + offset;

  ViewTransform panBy(Offset delta) => ViewTransform(scale, offset + delta);

  /// Scales by [factor] (kept within the limits) around [focal], which stays
  /// over the same point of the pattern.
  ViewTransform zoomAt(Offset focal, double factor, {required double minScale, required double maxScale}) {
    final s = (scale * factor).clamp(minScale, maxScale).toDouble();
    return ViewTransform(s, focal - toScene(focal) * s);
  }

  /// Moved back so the pattern overlaps [viewport] by at least 48 px (or all
  /// of it, when smaller) in both directions.
  ViewTransform clampTo(Size cells, Size viewport) {
    double axis(double at, double content, double view) {
      final keep = math.min(math.min(content, 48.0), view);
      return at.clamp(keep - content, view - keep).toDouble();
    }

    return ViewTransform(
      scale,
      Offset(axis(offset.dx, cells.width * scale, viewport.width),
          axis(offset.dy, cells.height * scale, viewport.height)),
    );
  }

  @override
  bool operator ==(Object other) => other is ViewTransform && other.scale == scale && other.offset == offset;

  @override
  int get hashCode => Object.hash(scale, offset);

  @override
  String toString() => 'ViewTransform($scale, $offset)';
}
