import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../../res/colours.dart';
import 'press_depth.dart';

enum CandyButtonStyle { primary, secondary, danger }

/// A pill button with a solid "thickness" underneath that sinks while pressed.
class CandyButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final CandyButtonStyle style;

  /// Fill the available width.
  final bool expand;

  const CandyButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.style = CandyButtonStyle.primary,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final (face, edge, ink) = !enabled
        ? (Colours.divider, Colours.divider, Colours.inkSub)
        : switch (style) {
            CandyButtonStyle.primary => (Colours.brand, Colours.brandDeep, Colors.white),
            CandyButtonStyle.secondary => (Colours.card, Colours.cardEdge, Colours.ink),
            CandyButtonStyle.danger => (Colours.danger, const Color(0xFFA9262D), Colors.white),
          };
    final label = DefaultTextStyle.merge(
      style: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w800),
      textAlign: TextAlign.center,
      child: IconTheme.merge(data: IconThemeData(color: ink, size: 20), child: child),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: PressDepth(
        depth: enabled ? 5 : 0,
        onTap: onPressed,
        // Centred on its own height (factor 1): a bottom bar or any loose slot must not stretch it.
        builder: (depth) => container.rounded22.ph20.color(face).minH(48)
            .shadow([BoxShadow(color: edge, offset: Offset(0, depth))])
            .child(Center(heightFactor: 1, widthFactor: expand ? null : 1, child: label)),
      ),
    );
  }
}
