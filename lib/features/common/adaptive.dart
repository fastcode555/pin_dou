import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

/// From this window width up, pages use the desktop layout (Material's "expanded" size class).
const double wideBreakpoint = 840;

/// Widest that lists and forms grow, so lines stay readable in a large window.
const double contentMaxWidth = 720;

/// Width of the control panel next to a preview or canvas in the two-pane layout.
const double sidePanelWidth = 360;

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideBreakpoint;

/// Columns in the projects grid: two on a phone, one more for each 240 px of a wide window, at most six.
int projectGridColumns(double width) => width < wideBreakpoint ? 2 : (width ~/ 240).clamp(3, 6);

/// Side padding that keeps a bottom bar's buttons within [contentMaxWidth] of the window's middle
/// (at least [min]).
double barInset(BuildContext context, {double min = 16}) {
  final w = MediaQuery.sizeOf(context).width;
  return w - 2 * min > contentMaxWidth ? (w - contentMaxWidth) / 2 : min;
}

/// [child] at most [contentMaxWidth] wide, centred along the top of the space it gets.
class ContentWidth extends StatelessWidget {
  final Widget child;

  const ContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) => container.topCenter.child(container.maxW(contentMaxWidth).child(child));
}

/// [main] (a preview or canvas) taking the room left of a [sidePanelWidth] [side] panel.
class TwoPane extends StatelessWidget {
  final Widget main;
  final Widget side;

  const TwoPane({super.key, required this.main, required this.side});

  @override
  Widget build(BuildContext context) => row.crossStretch.children([
        container.expanded.child(main),
        const VerticalDivider(width: 1),
        container.w(sidePanelWidth).child(side),
      ]);
}
