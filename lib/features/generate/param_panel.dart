import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../core/color/color_set.dart';
import '../../core/imaging/bilateral.dart';
import '../../core/imaging/params.dart';
import '../../data/palette_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/candy/candy_card.dart';
import '../common/candy/candy_choices.dart';
import '../common/format.dart';

const _presetLabels = {
  Preset.cartoon: '卡通',
  Preset.portrait: '人像',
  Preset.pet: '宠物',
  Preset.scenery: '风景',
};

const _smoothingLabels = {
  Smoothing.off: '关',
  Smoothing.weak: '弱',
  Smoothing.medium: '中',
  Smoothing.strong: '强',
};

/// F5 parameter controls. Every change is reported at once; the generation
/// scheduler debounces.
class ParamPanel extends StatelessWidget {
  final ProcessParams params;
  final String paletteId;

  /// Offered after the whole palettes; [colorSetId] is the chosen one, null for the whole [paletteId].
  final List<ColorSet> colorSets;
  final int? colorSetId;

  /// Owned colors in [paletteId]; null while the inventory loads.
  final int? ownedCount;
  final ValueChanged<ProcessParams> onChanged;
  final ValueChanged<String> onPaletteChanged;
  final ValueChanged<ColorSet> onColorSetChanged;

  /// "Only my colors" was switched on while nothing in the palette is owned.
  final VoidCallback onNothingOwned;

  const ParamPanel({
    super.key,
    required this.params,
    required this.paletteId,
    required this.colorSets,
    required this.colorSetId,
    required this.ownedCount,
    required this.onChanged,
    required this.onPaletteChanged,
    required this.onColorSetChanged,
    required this.onNothingOwned,
  });

  void _set(ProcessParams p) {
    if (p != params) onChanged(p);
  }

  @override
  Widget build(BuildContext context) {
    final p = params;
    Widget group(List<Widget> children) => CandyCard(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: column.crossStretch.spacing8.children(children),
        );
    Widget toggle(String title, bool value, ValueChanged<bool>? onChanged, {Widget? subtitle}) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: title.text.ink.f15.mk,
          subtitle: subtitle,
          value: value,
          onChanged: onChanged,
        );
    return column.crossStretch.spacing12.children([
      group([
        '风格'.text.inkSub.f13.bold.mk,
        CandyChoices<Preset>(
          options: [for (final preset in Preset.values) (preset, _presetLabels[preset]!)],
          selected: p.preset,
          // Choosing a style (again) resets every slider to its defaults.
          onSelected: (preset) => _set(ProcessParams.forPreset(preset).copyWith(onlyOwned: p.onlyOwned)),
        ),
        _slider('颜色数', 'colorCount', p.colorCount, 2, 40, (v) => p.copyWith(colorCount: v)),
        _slider('对比度', 'contrast', p.contrast, -50, 50, (v) => p.copyWith(contrast: v)),
        _slider('饱和度', 'saturation', p.saturation, -50, 50, (v) => p.copyWith(saturation: v)),
        _slider('亮度', 'brightness', p.brightness, -50, 50, (v) => p.copyWith(brightness: v)),
      ]),
      group([
        '平滑'.text.inkSub.f13.bold.mk,
        CandyChoices<Smoothing>(
          options: [for (final s in Smoothing.values) (s, _smoothingLabels[s]!)],
          selected: p.smoothing,
          onSelected: (v) => _set(p.copyWith(smoothing: v)),
        ),
        toggle('轮廓', p.outline, (v) => _set(p.copyWith(outline: v))),
        toggle('漫画线条', p.comic, (v) => _set(p.copyWith(comic: v)),
            subtitle: '加深眼睛、嘴等图里已有的深色线'.text.inkSub.f12.mk),
        if (p.comic)
          _slider('线条强度', 'comicStrength', p.comicStrength, 0, 100, (v) => p.copyWith(comicStrength: v)),
        toggle('每格取多数色', p.majority, (v) => _set(p.copyWith(majority: v)),
            subtitle: '边缘更干净，适合卡通图；照片可能偏色'.text.inkSub.f12.mk),
        toggle('孤豆清理', !p.dither && p.orphanThreshold >= 2,
            p.dither ? null : (v) => _set(p.copyWith(orphanThreshold: v ? 2 : 1)),
            subtitle: p.dither ? '抖动时不做孤豆清理'.text.inkSub.f12.mk : null),
        toggle('抖动', p.dither, (v) => _set(p.copyWith(dither: v))),
      ]),
      group([
        toggle(
          '只用我有的颜色',
          p.onlyOwned,
          ownedCount == null
              ? null
              : (v) => v && ownedCount == 0 ? onNothingOwned() : _set(p.copyWith(onlyOwned: v)),
          subtitle: ownedCount == null ? null : '库存里有 $ownedCount 种'.text.inkSub.f12.mk,
        ),
        '色卡 / 色库'.text.inkSub.f13.bold.mk,
        CandyChoices<String>(
          options: [
            for (final id in paletteIds) ('palette:$id', paletteLabel(id)),
            for (final s in colorSets) ('set:${s.id}', '${s.name} · ${s.codes.length} 色'),
          ],
          selected: colorSetId == null ? 'palette:$paletteId' : 'set:$colorSetId',
          onSelected: (key) => key.startsWith('palette:')
              ? onPaletteChanged(key.substring('palette:'.length))
              : onColorSetChanged(colorSets.firstWhere((s) => 'set:${s.id}' == key)),
        ),
        container.h6.mk,
      ]),
    ]);
  }

  Widget _slider(String label, String key, int value, int min, int max, ProcessParams Function(int) apply) =>
      column.crossStretch.children([
        row.spaceBetween.children([
          label.text.ink.f14.mk,
          '$value'.text.inkSub.f14.mk,
        ]),
        Slider(
          key: Key('slider-$key'),
          value: value.clamp(min, max).toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          label: '$value',
          onChanged: (v) => _set(apply(v.round())),
        ),
      ]);
}
