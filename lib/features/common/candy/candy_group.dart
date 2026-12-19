import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../../res/tailwind_ext.dart';
import 'candy_card.dart';

/// Rows of a list in one candy card, divided by hairlines, under an optional
/// small [title].
class CandyGroup extends StatelessWidget {
  final String? title;
  final List<Widget> children;

  const CandyGroup({super.key, this.title, required this.children});

  @override
  Widget build(BuildContext context) => column.crossStretch.children([
        if (title != null) container.ph8.pt16.pb8.child(title!.text.inkSub.f13.bold.mk),
        CandyCard(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: column.crossStretch.children([
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                children[i],
              ],
            ]),
          ),
        ),
      ]);
}
