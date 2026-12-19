import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../../res/colours.dart';
import '../../../res/tailwind_ext.dart';

/// Distance between pegboard dots, and their radius.
const double pegSpacing = 14;
const double pegRadius = 1.6;

/// The cream page with faint pegboard dots, fixed behind [child].
class PegboardBackground extends StatelessWidget {
  final Widget child;

  const PegboardBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      container.bg.child(CustomPaint(painter: const _PegboardPainter(), child: child));
}

class _PegboardPainter extends CustomPainter {
  const _PegboardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = Colours.dot;
    for (var y = pegSpacing / 2; y < size.height; y += pegSpacing) {
      for (var x = pegSpacing / 2; x < size.width; x += pegSpacing) {
        canvas.drawCircle(Offset(x, y), pegRadius, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_PegboardPainter oldDelegate) => false;
}
