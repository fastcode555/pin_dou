import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../common/adaptive.dart';
import '../../app/providers.dart';
import '../../core/boards/usage.dart';
import '../../core/color/palette.dart';
import '../../data/project_store.dart';
import '../../res/tailwind_ext.dart';
import '../common/format.dart';
import 'project_loader.dart';

/// F7 / F10: beads needed per color, for the whole project or one board, set
/// against the inventory.
class UsagePage extends StatelessWidget {
  final int projectId;

  const UsagePage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) => ProjectLoader(
        key: const Key('page-usage'),
        id: projectId,
        builder: (context, detail, palette) => _Usage(detail: detail, palette: palette),
      );
}

class _Usage extends ConsumerStatefulWidget {
  final ProjectDetail detail;
  final Palette palette;

  const _Usage({required this.detail, required this.palette});

  @override
  ConsumerState<_Usage> createState() => _UsageState();
}

class _UsageState extends ConsumerState<_Usage> {
  /// The board counted; null counts the whole pattern.
  String? _board;

  @override
  Widget build(BuildContext context) {
    final info = widget.detail.info;
    // Until the inventory has loaded there is nothing to compare with; once
    // it has, a color without an entry is one the user does not have.
    final inventory = ref.watch(inventoryProvider(info.paletteId)).valueOrNull;
    final counts = widget.detail.grid.counts(_board == null ? null : info.layout.rectOf(_board!));
    final stock = inventory == null
        ? null
        : {for (final e in inventory.values) e.code: (owned: e.owned, count: e.count)};
    final rows = usageRows(counts, widget.palette, stock: stock);
    final total = rows.fold(0, (n, r) => n + r.count);
    return Scaffold(
      appBar: AppBar(title: '用量'.text.f18.medium.mk),
      body: ContentWidth(child: column.crossStretch.children([
        listview.horizontal.h56.ph12.separated8.dataBuilder<String?>(
          [null, ...info.layout.boardIds],
          (context, i, board) => container.center.child(ChoiceChip(
            key: Key('scope-${board ?? 'all'}'),
            label: (board ?? '全图').text.mk,
            selected: _board == board,
            showCheckmark: false,
            onSelected: (_) => setState(() => _board = board),
          )),
        ),
        container.ph16.pb8.child('共 ${formatThousands(total)} 颗 · ${rows.length} 种颜色'.text.inkSub.f14.mk),
        rows.isEmpty
            ? container.expanded.center.child((_board == null ? '图纸里还没有豆子' : '这块板没有豆子').text.inkSub.f14.mk)
            : listview.expanded.dataBuilder(rows, (context, i, usage) => _UsageTile(usage: usage)),
      ])),
    );
  }
}

class _UsageTile extends StatelessWidget {
  final UsageRow usage;

  const _UsageTile({required this.usage});

  @override
  Widget build(BuildContext context) {
    final stock = switch (usage.stock) {
      Stock.unknown => null,
      Stock.missing => '没有'.text.danger.f14.mk,
      Stock.owned => '有'.text.inkSub.f14.mk,
      Stock.short => '缺 ${formatThousands(usage.shortBy)}'.text.danger.f14.mk,
      Stock.enough => '够'.text.inkSub.f14.mk,
    };
    final color = usage.color;
    return container.key(Key('usage-${color.code}')).ph16.pv8.child(
          row.spacing12.children([
            container.s28.rounded6.border1.borderDivider.color(Color(color.argb)).mk,
            container.w56.child(color.code.text.ink.f15.medium.mk),
            container.expanded.child('×${formatThousands(usage.count)}'.text.ink.f15.mk),
            if (stock != null) stock,
          ]),
        );
  }
}
