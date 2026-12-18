import 'package:flutter/material.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../core/imaging/bilateral.dart';
import '../../core/imaging/params.dart';
import '../../res/tailwind_ext.dart';
import '../common/palette_switcher.dart';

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

  /// Owned colors in [paletteId]; null while the inventory loads.
  final int? ownedCount;
  final ValueChanged<ProcessParams> onChanged;
  final ValueChanged<String> onPaletteChanged;

  /// "Only my colors" was switched on while nothing in the palette is owned.
  final VoidCallback onNothingOwned;

  const ParamPanel({
    super.key,
    required this.params,
    required this.paletteId,
    required this.ownedCount,
    required this.onChanged,
    required this.onPaletteChanged,
    required this.onNothingOwned,
  });

  void _set(ProcessParams p) {
    if (p != params) onChanged(p);
  }

  @override
  Widget build(BuildContext context) {
    final p = params;
    return column.crossStretch.spacing8.children([
      '风格'.text.inkSub.f13.mk,
      wrap.spacing8.runSpacing8.children([
        for (final preset in Preset.values)
          ChoiceChip(
            label: _presetLabels[preset]!.text.mk,
            selected: p.preset == preset,
            // Choosing a style (again) resets every slider to its defaults.
            onSelected: (_) => _set(ProcessParams.forPreset(preset).copyWith(onlyOwned: p.onlyOwned)),
          ),
      ]),
      _slider('颜色数', 'colorCount', p.colorCount, 2, 40, (v) => p.copyWith(colorCount: v)),
      _slider('对比度', 'contrast', p.contrast, -50, 50, (v) => p.copyWith(contrast: v)),
      _slider('饱和度', 'saturation', p.saturation, -50, 50, (v) => p.copyWith(saturation: v)),
      _slider('亮度', 'brightness', p.brightness, -50, 50, (v) => p.copyWith(brightness: v)),
      '平滑'.text.inkSub.f13.mk,
      SegmentedButton<Smoothing>(
        segments: [
          for (final s in Smoothing.values) ButtonSegment(value: s, label: _smoothingLabels[s]!.text.mk),
        ],
        selected: {p.smoothing},
        showSelectedIcon: false,
        onSelectionChanged: (v) => _set(p.copyWith(smoothing: v.single)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: '轮廓'.text.ink.f15.mk,
        value: p.outline,
        onChanged: (v) => _set(p.copyWith(outline: v)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: '漫画线条'.text.ink.f15.mk,
        subtitle: '加深眼睛、嘴等图里已有的深色线'.text.inkSub.f12.mk,
        value: p.comic,
        onChanged: (v) => _set(p.copyWith(comic: v)),
      ),
      if (p.comic) _slider('线条强度', 'comicStrength', p.comicStrength, 0, 100, (v) => p.copyWith(comicStrength: v)),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: '每格取多数色'.text.ink.f15.mk,
        subtitle: '边缘更干净，适合卡通图；照片可能偏色'.text.inkSub.f12.mk,
        value: p.majority,
        onChanged: (v) => _set(p.copyWith(majority: v)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: '孤豆清理'.text.ink.f15.mk,
        subtitle: p.dither ? '抖动时不做孤豆清理'.text.inkSub.f12.mk : null,
        value: !p.dither && p.orphanThreshold >= 2,
        onChanged: p.dither ? null : (v) => _set(p.copyWith(orphanThreshold: v ? 2 : 1)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: '抖动'.text.ink.f15.mk,
        value: p.dither,
        onChanged: (v) => _set(p.copyWith(dither: v)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: '只用我有的颜色'.text.ink.f15.mk,
        subtitle: ownedCount == null ? null : '库存里有 $ownedCount 种'.text.inkSub.f12.mk,
        value: p.onlyOwned,
        onChanged: ownedCount == null
            ? null
            : (v) => v && ownedCount == 0 ? onNothingOwned() : _set(p.copyWith(onlyOwned: v)),
      ),
      '色卡'.text.inkSub.f13.mk,
      PaletteSwitcher(selected: paletteId, onChanged: onPaletteChanged),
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
