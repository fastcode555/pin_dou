import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../../res/colours.dart';
import '../../../res/tailwind_ext.dart';
import 'press_depth.dart';

/// A white card with rounded corners and a solid edge underneath; sinks
/// while pressed when it has [onTap].
class CandyCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  const CandyCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(12)});

  @override
  Widget build(BuildContext context) => PressDepth(
        depth: 4,
        onTap: onTap,
        builder: (depth) => container.card.rounded20
            .shadow([BoxShadow(color: Colours.cardEdge, offset: Offset(0, depth))])
            .padding(padding)
            .child(child),
      );
}
