import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/color/color_set.dart';
import '../../res/colours.dart';
import '../../res/tailwind_ext.dart';
import '../common/candy/bead_art.dart';
import '../common/candy/candy_card.dart';

/// 「我的色库」 at the top of my beads: one small candy card per color set (a few of its beads, its name and
/// size), then one to make a new set. Each opens the color set page.
class ColorSetsStrip extends ConsumerWidget {
  const ColorSetsStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sets = ref.watch(colorSetsProvider).valueOrNull ?? const <ColorSet>[];
    // Raw scroll view and SizedBox: flutter_tailwind has no horizontal scroll builder.
    return column.crossStretch.spacing8.children([
      container.ph16.pt8.child('我的色库'.text.inkSub.f13.bold.mk),
      SizedBox(
        height: 104,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: row.crossStart.spacing10.children([
            for (final s in sets)
              _Card(
                key: Key('color-set-${s.id}'),
                onTap: () => context.push('/inventory/sets/${s.id}'),
                child: column.crossStart.spacing4.children([
                  _Beads(set: s),
                  s.name.text.ink.f14.bold.maxLine1.ellipsis.mk,
                  '${s.codes.length} 色'.text.inkSub.f12.mk,
                ]),
              ),
            _Card(
              key: const Key('new-color-set'),
              onTap: () => context.push('/inventory/sets/new'),
              child: column.center.spacing4.children([
                Icons.add_circle_outline.icon.brand.s26.mk,
                '新建色库'.text.brandText.f13.bold.mk,
              ]),
            ),
          ]),
        ),
      ),
    ]);
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;

  const _Card({super.key, required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 120,
        height: 96,
        child: CandyCard(onTap: onTap, padding: const EdgeInsets.fromLTRB(12, 10, 12, 8), child: child),
      );
}

/// The first few beads of [set], in palette order.
class _Beads extends ConsumerWidget {
  final ColorSet set;

  const _Beads({required this.set});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(paletteProvider(set.paletteId)).valueOrNull;
    final shown = palette == null ? const <int>[] : set.indicesIn(palette).take(5).toList();
    return sizedBox.h16.child(row.spacing2.children([
      for (final i in shown) BeadDot(color: Color(palette!.colors[i].argb), size: 16),
      if (shown.isEmpty) const BeadDot(color: Colours.cardEdge, size: 16),
    ]));
  }
}
