import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../res/colours.dart';
import '../../res/tailwind_ext.dart';
import '../common/candy/bead_art.dart';
import '../common/candy/bead_logo.dart';
import '../common/candy/candy_button.dart';
import '../common/candy/candy_card.dart';

const _beadColors = [Colours.brandSoft, Colours.candyYellow, Colours.candyMint, Colours.candySky];

/// The little party when a board (or the whole work) is finished: candy
/// beads drop from the top for 1.5 s around a card with 「下一块」 and 「留在这里」.
class BoardCelebration extends StatefulWidget {
  final String title;
  final int beads;
  final bool hasNext;

  const BoardCelebration({super.key, required this.title, required this.beads, required this.hasNext});

  /// Shows the celebration over [context]; 「下一块」 closes it and calls [onNext].
  static Future<void> show(
    BuildContext context, {
    required String title,
    required int beads,
    required VoidCallback onNext,
    bool hasNext = true,
  }) async {
    final next = await showGeneralDialog<bool>(
      context: context,
      barrierLabel: title,
      barrierColor: const Color(0x334A2F2A),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => BoardCelebration(title: title, beads: beads, hasNext: hasNext),
      transitionBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
    );
    if (next == true) onNext();
  }

  @override
  State<BoardCelebration> createState() => _BoardCelebrationState();
}

class _BoardCelebrationState extends State<BoardCelebration> with SingleTickerProviderStateMixin {
  late final AnimationController _fall =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final List<_Bead> _beads;
  bool _falling = false;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    _beads = [
      for (var i = 0; i < widget.beads; i++)
        _Bead(
          x: rnd.nextDouble(),
          delay: rnd.nextDouble() * 0.35,
          size: 12 + rnd.nextDouble() * 10,
          color: _beadColors[rnd.nextInt(_beadColors.length)],
        ),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_falling || _fall.isCompleted || MediaQuery.disableAnimationsOf(context)) return;
    _falling = true;
    _fall.forward().whenComplete(() {
      if (mounted) setState(() => _falling = false);
    });
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = CandyCard(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
      child: column.min.crossStretch.spacing12.children([
        const Center(child: BeadLogo(size: 44)),
        widget.title.text.ink.f20.bold.center.mk,
        if (widget.hasNext)
          CandyButton(expand: true, onPressed: () => Navigator.pop(context, true), child: '下一块'.text.mk),
        CandyButton(
          expand: true,
          style: CandyButtonStyle.secondary,
          onPressed: () => Navigator.pop(context, false),
          child: '留在这里'.text.mk,
        ),
      ]),
    );
    return stack.children([
      if (_falling)
        Positioned.fill(
          key: const Key('falling-beads'),
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _fall,
              builder: (context, _) => CustomPaint(painter: _FallPainter(_beads, _fall.value)),
            ),
          ),
        ),
      Center(child: container.w(300).child(Material(type: MaterialType.transparency, child: card))),
    ]);
  }
}

class _Bead {
  final double x;
  final double delay;
  final double size;
  final Color color;

  const _Bead({required this.x, required this.delay, required this.size, required this.color});
}

class _FallPainter extends CustomPainter {
  final List<_Bead> beads;
  final double t;

  const _FallPainter(this.beads, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in beads) {
      final local = ((t - b.delay) / (1 - b.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      // Falls under gravity past the bottom edge, with one small hop on the way.
      final travel = size.height + 2 * b.size;
      final hop = 36 * math.sin(math.pi * ((local - 0.45) / 0.2).clamp(0.0, 1.0));
      final y = -b.size + travel * local * local - hop;
      paintBead(canvas, Offset(b.x * size.width, y), b.size, b.color);
    }
  }

  @override
  bool shouldRepaint(_FallPainter old) => old.t != t;
}
