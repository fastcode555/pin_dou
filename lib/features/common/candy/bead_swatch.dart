import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../../core/color/palette.dart';
import '../../../res/tailwind_ext.dart';
import 'bead_art.dart';

/// One palette color in a grid: a bead over its [label], with a brand check badge while [checked]
/// (keyed [checkKey]).
class BeadSwatch extends StatelessWidget {
  final PaletteColor color;
  final bool checked;
  final String label;
  final Key? checkKey;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const BeadSwatch({
    super.key,
    required this.color,
    required this.checked,
    required this.label,
    this.checkKey,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) => column.spacing4.children([
        container.expanded.child(stack.children([
          Center(child: AspectRatio(aspectRatio: 1, child: BeadDot(color: Color(color.argb)))),
          if (checked)
            positioned.t2.r2.child(
              container.key(checkKey).brand.s16.rounded8.center.child(Icons.check.icon.white.s12.mk),
            ),
        ])),
        label.text.ink.f11.bold.maxLine1.ellipsis.mk,
      ]).click(onTap: onTap, onLongPress: onLongPress, debounce: false);
}
