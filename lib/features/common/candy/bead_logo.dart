import 'package:flutter/material.dart';

import '../../../res/colours.dart';

/// Colors of the nine logo beads, row by row.
const List<Color> logoBeadColors = [
  Colours.brandSoft, Colours.candyYellow, Colours.candyMint, //
  Colours.candySky, Colours.brandSoft, Colours.candyYellow,
  Colours.candyMint, Colours.candySky, Colours.brandSoft,
];

/// Three by three candy beads, the app's mark.
class BeadLogo extends StatelessWidget {
  final double size;

  const BeadLogo({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 3;
    final hole = Paint()..color = Colours.bg;
    for (var i = 0; i < 9; i++) {
      final c = Offset((i % 3 + 0.5) * cell, (i ~/ 3 + 0.5) * cell);
      canvas
        ..drawCircle(c, cell * 0.44, Paint()..color = logoBeadColors[i])
        ..drawCircle(c, cell * 0.15, hole);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}
