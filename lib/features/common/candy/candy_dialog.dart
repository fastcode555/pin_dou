import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../../res/colours.dart';
import '../../../res/tailwind_ext.dart';
import 'bead_art.dart';

/// The candy look for every dialog: a white card with a solid edge underneath, three beads over the
/// centred [title], the [content] (scrolls when the keyboard leaves too little room), and the
/// [actions] — usually [CandyButton]s — sharing one row equally.
class CandyDialog extends StatelessWidget {
  final String? title;
  final Widget? content;
  final List<Widget> actions;

  const CandyDialog({super.key, this.title, this.content, required this.actions});

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        // Raw ConstrainedBox: flutter_tailwind has no max-width getter.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: container.card.rounded20.p20
              .shadow([const BoxShadow(color: Colours.cardEdge, offset: Offset(0, 5))])
              .child(column.min.crossStretch.children([
                row.center.spacing6.children(const [
                  BeadDot(color: Colours.brand, size: 14),
                  BeadDot(color: Colours.candyYellow, size: 14),
                  BeadDot(color: Colours.candyMint, size: 14),
                ]),
                if (title != null) container.pt12.child(title!.text.ink.f18.w800.center.mk),
                if (content != null)
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(top: 12),
                      child: DefaultTextStyle.merge(
                        style: const TextStyle(color: Colours.ink, fontSize: 15, height: 1.5),
                        child: content!,
                      ),
                    ),
                  ),
                container.pt20.child(row.spacing12.children([for (final a in actions) Expanded(child: a)])),
              ])),
        ),
      );
}
