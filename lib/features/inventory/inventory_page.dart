import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../app/providers.dart';
import '../../core/color/palette.dart';
import '../../data/inventory_repository.dart';
import '../../data/palette_repository.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/format.dart';

/// F10: which beads I own, per palette.
class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  /// null = follow the default palette from settings.
  String? _paletteId;
  String _query = '';
  bool _ownedOnly = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).valueOrNull ?? AppSettings.defaults;
    final paletteId = _paletteId ?? settings.defaultPaletteId;
    final palette = ref.watch(paletteProvider(paletteId)).valueOrNull;
    final inventory = ref.watch(inventoryProvider(paletteId)).valueOrNull ?? const {};

    return Scaffold(
      key: const Key('page-inventory'),
      appBar: AppBar(title: '我的豆子'.text.f18.medium.mk),
      body: column.crossStretch.children([
        container.ph16.pt8.child(
          SegmentedButton<String>(
            segments: [
              for (final id in paletteIds) ButtonSegment(value: id, label: paletteLabel(id).text.mk),
            ],
            selected: {paletteId},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _paletteId = s.single),
          ),
        ),
        if (palette != null) ...[
          container.ph16.pt12.child(
            '已拥有 ${_ownedCount(palette, inventory)} / ${palette.colors.length}'.text.inkSub.f13.mk,
          ),
          container.ph16.pt8.child(row.spacing8.children([
            Expanded(
              child: TextField(
                key: const Key('inventory-search'),
                decoration: const InputDecoration(
                  hintText: '搜索色号，如 A2',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _query = v.trim().toUpperCase()),
              ),
            ),
            FilterChip(
              label: '只看已拥有'.text.mk,
              selected: _ownedOnly,
              onSelected: (v) => setState(() => _ownedOnly = v),
            ),
          ])),
          container.expanded.child(
            gridview.crossAxisCount6.ratio75.p16.crossSpacing8.mainSpacing8.dataBuilder<PaletteColor>(
              _visible(palette, inventory),
              (context, index, c) => _Swatch(
                color: c,
                owned: inventory[c.code]?.owned ?? false,
                count: inventory[c.code]?.count,
                onTap: () => ref
                    .read(inventoryRepositoryProvider)
                    .setOwned(paletteId, c.code, !(inventory[c.code]?.owned ?? false)),
                onLongPress: () => _editCount(paletteId, c.code, inventory[c.code]?.count),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  int _ownedCount(Palette palette, Map<String, InventoryEntry> inventory) =>
      palette.colors.where((c) => inventory[c.code]?.owned ?? false).length;

  List<PaletteColor> _visible(Palette palette, Map<String, InventoryEntry> inventory) => [
        for (final c in palette.colors)
          if (c.code.startsWith(_query) && (!_ownedOnly || (inventory[c.code]?.owned ?? false))) c,
      ];

  Future<void> _editCount(String paletteId, String code, int? current) => showDialog<void>(
        context: context,
        builder: (context) => _CountDialog(
          code: code,
          initial: current,
          onSubmit: (count) => ref.read(inventoryRepositoryProvider).setCount(paletteId, code, count),
        ),
      );
}

class _Swatch extends StatelessWidget {
  final PaletteColor color;
  final bool owned;
  final int? count;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _Swatch({
    required this.color,
    required this.owned,
    required this.count,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return container.key(Key('swatch-${color.code}')).child(
          column.spacing4.children([
            container.expanded.child(stack.children([
              container.color(Color(color.argb)).rounded8.border1.borderDivider.sInfinity.mk,
              if (owned)
                positioned.t2.r2.child(
                  container.key(Key('owned-${color.code}')).brand.s16.rounded8.center.child(
                        Icons.check.icon.white.s12.mk,
                      ),
                ),
            ])),
            (count == null ? color.code : '${color.code}·$count').text.ink.f11.maxLine1.ellipsis.mk,
          ]),
        ).click(onTap: onTap, onLongPress: onLongPress);
  }
}

class _CountDialog extends StatefulWidget {
  final String code;
  final int? initial;
  final Future<void> Function(int? count) onSubmit;

  const _CountDialog({required this.code, required this.initial, required this.onSubmit});

  @override
  State<_CountDialog> createState() => _CountDialogState();
}

class _CountDialogState extends State<_CountDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial?.toString() ?? '');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    // Empty = owned without counting.
    final count = text.isEmpty ? null : int.tryParse(text);
    if (text.isNotEmpty && (count == null || count < 0)) {
      setState(() => _error = '请输入 0 或正整数');
      return;
    }
    await widget.onSubmit(count);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: '设置数量'.text.f18.medium.mk,
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: widget.code,
          hintText: '留空表示只标记拥有',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: '取消'.text.mk),
        TextButton(onPressed: _submit, child: '确定'.text.brand.mk),
      ],
    );
  }
}
