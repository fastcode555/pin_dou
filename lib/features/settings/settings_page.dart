import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../common/adaptive.dart';
import '../../app/providers.dart';
import '../../core/boards/board_layout.dart';
import '../../core/boards/print_plan.dart';
import '../../data/palette_repository.dart';
import '../../data/settings_repository.dart';
import '../../res/colours.dart';
import '../../res/tailwind_ext.dart';
import '../common/format.dart';
import '../common/number_dialog.dart';

const _numberingLabels = {RulerNumbering.perBoard: '每块板从 1 开始', RulerNumbering.continuous: '整图连续递增'};

/// F12: defaults, size calibration, palette corrections, about.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).valueOrNull ?? AppSettings.defaults;
    Future<void> save(AppSettings next) => ref.read(settingsRepositoryProvider).save(next);

    return Scaffold(
      key: const Key('page-settings'),
      appBar: AppBar(title: '设置'.text.f18.medium.mk),
      body: ContentWidth(child: ListView(children: [
        const _Section('默认'),
        _Item('默认色卡', paletteLabel(s.defaultPaletteId), () async {
          final v = await _choose(context, '默认色卡', {for (final id in paletteIds) id: paletteLabel(id)},
              s.defaultPaletteId);
          if (v != null) await save(s.copyWith(defaultPaletteId: v));
        }),
        _Item('默认板型', '${s.defaultBoard.pegs} 钉', () async {
          final v = await _choose(
              context, '默认板型', {for (final b in BoardType.values) b: '${b.pegs} 钉'}, s.defaultBoard);
          if (v != null) await save(s.copyWith(defaultBoard: v));
        }),
        _Item('打印纸张', s.paper.name.toUpperCase(), () async {
          final v = await _choose(
              context, '打印纸张', {for (final p in Paper.values) p: p.name.toUpperCase()}, s.paper);
          if (v != null) await save(s.copyWith(paper: v));
        }),
        _Item('整图坐标编号', _numberingLabels[s.rulerNumbering]!, () async {
          final v = await _choose(context, '整图坐标编号', _numberingLabels, s.rulerNumbering);
          if (v != null) await save(s.copyWith(rulerNumbering: v));
        }),
        const _Section('尺寸校准'),
        _Item('钉距', '${s.pitchMm.toStringAsFixed(2)} mm', () async {
          final pitch = await showNumberDialog(
            context,
            title: '校准钉距',
            message: '量一下 52 钉板从第 1 颗到第 52 颗钉的距离（mm）',
            validate: (mm) {
              final p = pitchFromMeasured52(mm);
              return p < minPitchMm || p > maxPitchMm ? '数值超出范围，请重新测量' : null;
            },
          );
          if (pitch != null) await save(s.copyWith(pitchMm: pitchFromMeasured52(pitch)));
        }),
        _Item('熨烫收缩率', '${s.shrinkPct.toStringAsFixed(1)}%', () async {
          final pct = await showNumberDialog(
            context,
            title: '熨烫收缩率（%）',
            message: '熨烫后作品会略微缩小，一般在 2–3%',
            initial: s.shrinkPct.toString(),
            validate: (v) => v < minShrinkPct || v > maxShrinkPct ? '请输入 0–10 之间的数' : null,
          );
          if (pct != null) await save(s.copyWith(shrinkPct: pct));
        }),
        const _Section('色卡'),
        _Item('色值修正', '', () => context.go('/settings/overrides')),
        const _Section('其他'),
        _Item('关于', '', () => context.go('/settings/about')),
      ])),
    );
  }

  Future<T?> _choose<T>(BuildContext context, String title, Map<T, String> options, T current) =>
      showModalBottomSheet<T>(
        context: context,
        builder: (context) => SafeArea(
          child: column.min.children([
            container.p16.child(title.text.ink.f16.medium.mk),
            for (final e in options.entries)
              ListTile(
                title: e.value.text.ink.f15.mk,
                trailing: e.key == current ? Icons.check.icon.brand.s20.mk : null,
                onTap: () => Navigator.pop(context, e.key),
              ),
          ]),
        ),
      );
}

class _Section extends StatelessWidget {
  final String title;

  const _Section(this.title);

  @override
  Widget build(BuildContext context) => container.ph16.pt20.pb6.child(title.text.inkSub.f13.mk);
}

class _Item extends StatelessWidget {
  final String title;
  final String value;
  final VoidCallback onTap;

  const _Item(this.title, this.value, this.onTap);

  @override
  Widget build(BuildContext context) => ListTile(
        tileColor: Colours.card,
        title: title.text.ink.f15.mk,
        trailing: row.min.spacing4.children([
          if (value.isNotEmpty) value.text.inkSub.f14.mk,
          Icons.chevron_right.icon.inkSub.s20.mk,
        ]),
        onTap: onTap,
      );
}
