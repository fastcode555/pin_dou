import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../core/color/palette.dart';
import '../../res/tailwind_ext.dart';
import '../common/candy/bead_art.dart';

/// Lets the user pick a palette color; returns its palette index, or null
/// when dismissed. [used] (palette indices, most used first) is offered first.
Future<int?> showColorPicker(
  BuildContext context, {
  required Palette palette,
  required List<int> used,
  required String title,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => sizedBox.h(MediaQuery.sizeOf(context).height * 0.7).child(
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              title.text.ink.f16.medium.mk,
              if (used.isNotEmpty) ...[
                container.pt16.pb8.child('本图用到'.text.inkSub.f13.mk),
                _Swatches(palette: palette, indices: used),
              ],
              container.pt16.pb8.child('全部颜色'.text.inkSub.f13.mk),
              _Swatches(palette: palette, indices: [for (var i = 0; i < palette.colors.length; i++) i]),
            ],
          ),
        ),
  );
}

class _Swatches extends StatelessWidget {
  final Palette palette;
  final List<int> indices;

  const _Swatches({required this.palette, required this.indices});

  @override
  Widget build(BuildContext context) => wrap.spacing8.runSpacing8.children([
        for (final i in indices)
          container.key(Key('swatch-${palette.colors[i].code}')).w48.child(
                column.min.spacing2.children([
                  BeadDot(color: Color(palette.colors[i].argb), size: 32),
                  palette.colors[i].code.text.ink.f11.mk,
                ]),
              ).click(onTap: () => Navigator.pop(context, i), debounce: false),
      ]);
}
