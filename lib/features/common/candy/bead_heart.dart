import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../res/colours.dart';

/// The empty-state illustration, 13 by 13 pegs; `X` is a pink bead.
const List<String> heartPattern = [
  '.............',
  '.............',
  '...XX...XX...',
  '..XXXX.XXXX..',
  '..XXXXXXXXX..',
  '..XXXXXXXXX..',
  '...XXXXXXX...',
  '....XXXXX....',
  '.....XXX.....',
  '......X......',
  '.............',
  '.............',
  '.............',
];

/// A pink bead heart on a small pegboard. Its beads pop out from the middle
/// (700 ms), then it bobs once every 4 s; still when animations are disabled.
class BeadHeart extends StatefulWidget {
  final double size;

  const BeadHeart({super.key, this.size = 180});

  @override
  State<BeadHeart> createState() => _BeadHeartState();
}

class _BeadHeartState extends State<BeadHeart> with TickerProviderStateMixin {
  static const _bobEvery = Duration(seconds: 4);

  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  Timer? _bobTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pop.value = 1;
      return;
    }
    _pop.forward().whenComplete(() {
      if (!mounted) return;
      _bobTimer = Timer.periodic(_bobEvery, (_) => _bob.forward(from: 0));
    });
  }

  @override
  void dispose() {
    _bobTimer?.cancel();
    _pop.dispose();
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_pop, _bob]),
        builder: (context, _) => Transform.translate(
          offset: Offset(0, -4 * math.sin(math.pi * _bob.value)),
          child: CustomPaint(size: Size.square(widget.size), painter: _HeartPainter(_pop.value)),
        ),
      );
}

/// Beads of [heartPattern] as (column, row), nearest the heart's middle first.
final List<(int, int, double)> _beads = () {
  final cells = <(int, int)>[
    for (var y = 0; y < heartPattern.length; y++)
      for (var x = 0; x < heartPattern[y].length; x++)
        if (heartPattern[y][x] == 'X') (x, y),
  ];
  const cx = 6.0, cy = 5.0;
  double dist((int, int) c) => math.sqrt(math.pow(c.$1 - cx, 2) + math.pow(c.$2 - cy, 2));
  final far = cells.map(dist).reduce(math.max);
  return [for (final c in cells) (c.$1, c.$2, dist(c) / far)];
}();

class _HeartPainter extends CustomPainter {
  /// 0..1 through the pop-in.
  final double t;

  const _HeartPainter(this.t);

  /// A bead's size during the pop-in: 0 → 1.15 → 1 over its own 40 % of the
  /// run, starting later the further it is from the middle.
  static double _scale(double t, double delay) {
    final local = ((t - delay * 0.6) / 0.4).clamp(0.0, 1.0);
    return local < 0.6 ? 1.15 * local / 0.6 : 1.15 - 0.15 * (local - 0.6) / 0.4;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 13;
    final dot = Paint()..color = Colours.dot;
    for (var y = 0; y < 13; y++) {
      for (var x = 0; x < 13; x++) {
        canvas.drawCircle(Offset((x + 0.5) * cell, (y + 0.5) * cell), cell * 0.12, dot);
      }
    }
    final bead = Paint()..color = Colours.brandSoft;
    final hole = Paint()..color = const Color(0x1F000000);
    for (final (x, y, delay) in _beads) {
      final s = _scale(t, delay);
      if (s <= 0) continue;
      final c = Offset((x + 0.5) * cell, (y + 0.5) * cell);
      canvas
        ..drawCircle(c, cell * 0.47 * s, bead)
        ..drawCircle(c, cell * 0.16 * s, hole);
    }
  }

  @override
  bool shouldRepaint(_HeartPainter old) => old.t != t;
}
