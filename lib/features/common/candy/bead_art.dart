import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/color/palette.dart';
import '../../../core/grid/bead_grid.dart';
import '../../../res/colours.dart';

/// Below this many logical pixels per cell, beads are drawn as plain squares.
const double minRoundCell = 4;

/// Above this many cells, [BeadArtView] draws once into a cached image.
const int maxDirectCells = 10000;

const _hole = Color(0x1F000000);

/// Paints [grid] (or its [region]) into [dst] as beads on a pegboard: a round
/// bead with a darker hole per filled cell, a faint [empty] dot per empty
/// cell. Cells stay square and the drawing is centred in [dst]; below
/// [minRoundCell] per cell, filled cells are squares and empty ones are blank.
void paintBeads(Canvas canvas, Rect dst, BeadGrid grid, Palette palette,
    {GridRect? region, Color empty = Colours.dot}) {
  final r = region ?? GridRect(0, 0, grid.width, grid.height);
  if (r.width == 0 || r.height == 0) return;
  final cell = math.min(dst.width / r.width, dst.height / r.height);
  final left = dst.left + (dst.width - cell * r.width) / 2, top = dst.top + (dst.height - cell * r.height) / 2;
  final round = cell >= minRoundCell;
  final paint = Paint()..isAntiAlias = round;
  final hole = Paint()..color = _hole;
  final dot = Paint()..color = empty;
  for (var y = 0; y < r.height; y++) {
    for (var x = 0; x < r.width; x++) {
      final v = grid.at(r.x + x, r.y + y);
      final c = Offset(left + (x + 0.5) * cell, top + (y + 0.5) * cell);
      if (v == 0) {
        if (round) canvas.drawCircle(c, cell * 0.16, dot);
        continue;
      }
      paint.color = Color(palette.colors[v - 1].argb);
      if (!round) {
        canvas.drawRect(Rect.fromLTWH(left + x * cell, top + y * cell, cell, cell), paint);
        continue;
      }
      canvas
        ..drawCircle(c, cell * 0.47, paint)
        ..drawCircle(c, cell * 0.16, hole);
    }
  }
}

/// [grid] (or its [region]) as beads at [cellPx] pixels per cell, on [background].
/// The caller disposes the image.
Future<ui.Image> renderBeadImage(BeadGrid grid, Palette palette,
    {GridRect? region, required int cellPx, Color background = Colours.card}) async {
  final r = region ?? GridRect(0, 0, grid.width, grid.height);
  final w = math.max(1, r.width * cellPx), h = math.max(1, r.height * cellPx);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final dst = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
  canvas.drawRect(dst, Paint()..color = background);
  paintBeads(canvas, dst, grid, palette, region: r);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
  }
}

/// [grid] (or its [region]) drawn as beads to fit the available space. Up to
/// [maxDirectCells] cells it paints directly; larger grids are drawn once into
/// an image about 1024 px on the long side, redrawn when the grid changes.
class BeadArtView extends StatefulWidget {
  final BeadGrid grid;
  final Palette palette;
  final GridRect? region;

  const BeadArtView({super.key, required this.grid, required this.palette, this.region});

  @override
  State<BeadArtView> createState() => _BeadArtViewState();
}

class _BeadArtViewState extends State<BeadArtView> {
  ui.Image? _image;
  int _generation = 0;

  GridRect get _rect => widget.region ?? GridRect(0, 0, widget.grid.width, widget.grid.height);

  bool get _cached => _rect.width * _rect.height > maxDirectCells;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void didUpdateWidget(BeadArtView old) {
    super.didUpdateWidget(old);
    if (old.grid != widget.grid || old.palette != widget.palette || old.region != widget.region) _render();
  }

  Future<void> _render() async {
    final generation = ++_generation;
    if (!_cached) {
      _setImage(null);
      return;
    }
    final r = _rect;
    final cellPx = math.max(1, 1024 ~/ math.max(r.width, r.height));
    final image = await renderBeadImage(widget.grid, widget.palette, region: r, cellPx: cellPx);
    if (!mounted || generation != _generation) {
      image.dispose();
      return;
    }
    _setImage(image);
  }

  void _setImage(ui.Image? image) {
    final old = _image;
    if (mounted) setState(() => _image = image);
    old?.dispose();
  }

  @override
  void dispose() {
    _generation++;
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = _rect;
    if (_cached) {
      final image = _image;
      if (image == null) return const SizedBox.expand();
      return RawImage(image: image, fit: BoxFit.contain, filterQuality: FilterQuality.medium);
    }
    return AspectRatio(
      aspectRatio: r.width / r.height,
      child: CustomPaint(painter: _BeadPainter(widget.grid, widget.palette, widget.region)),
    );
  }
}

class _BeadPainter extends CustomPainter {
  final BeadGrid grid;
  final Palette palette;
  final GridRect? region;

  _BeadPainter(this.grid, this.palette, this.region);

  @override
  void paint(Canvas canvas, Size size) => paintBeads(canvas, Offset.zero & size, grid, palette, region: region);

  @override
  bool shouldRepaint(_BeadPainter old) => old.grid != grid || old.palette != palette || old.region != region;
}
