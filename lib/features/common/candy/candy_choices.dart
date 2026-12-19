import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

/// One-of-several options as candy chips (the theme styles [ChoiceChip]),
/// in place of a segmented button.
class CandyChoices<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T>? onSelected;

  const CandyChoices({super.key, required this.options, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) => wrap.spacing8.runSpacing8.children([
        for (final (value, label) in options)
          ChoiceChip(
            label: label.text.mk,
            selected: value == selected,
            showCheckmark: false,
            onSelected: onSelected == null ? null : (_) => onSelected!(value),
          ),
      ]);
}
