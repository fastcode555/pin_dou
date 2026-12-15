import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../data/palette_repository.dart';
import 'format.dart';

/// MARD 221 / MARD 291 toggle; page-local, does not change settings.
class PaletteSwitcher extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const PaletteSwitcher({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
        segments: [
          for (final id in paletteIds) ButtonSegment(value: id, label: paletteLabel(id).text.mk),
        ],
        selected: {selected},
        showSelectedIcon: false,
        onSelectionChanged: (s) => onChanged(s.single),
      );
}
