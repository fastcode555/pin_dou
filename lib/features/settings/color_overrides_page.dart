import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../app/providers.dart';
import '../../core/color/palette.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/adaptive.dart';
import '../common/candy/bead_art.dart';
import '../common/candy/candy_button.dart';
import '../common/candy/candy_dialog.dart';
import '../common/candy/candy_group.dart';
import '../common/palette_switcher.dart';

/// Per-palette hex corrections to match the physical bead cards.
class ColorOverridesPage extends ConsumerStatefulWidget {
  const ColorOverridesPage({super.key});

  @override
  ConsumerState<ColorOverridesPage> createState() => _ColorOverridesPageState();
}

class _ColorOverridesPageState extends ConsumerState<ColorOverridesPage> {
  String? _paletteId;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).valueOrNull ?? AppSettings.defaults;
    final paletteId = _paletteId ?? settings.defaultPaletteId;
    final base = ref.watch(basePaletteProvider(paletteId)).valueOrNull;
    final overrides = ref.watch(colorOverridesProvider(paletteId)).valueOrNull ?? const {};
    final baseByCode = {for (final c in base?.colors ?? const <PaletteColor>[]) c.code: c};
    final codes = overrides.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: '色值修正'.text.f18.bold.mk),
      floatingActionButton: base == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _add(paletteId, baseByCode),
              icon: const Icon(Icons.add),
              label: '添加修正'.text.mk,
            ),
      body: ContentWidth(child: column.crossStretch.children([
        container.ph16.pt8.child(PaletteSwitcher(
          selected: paletteId,
          onChanged: (id) => setState(() => _paletteId = id),
        )),
        container.ph16.pt8.child(
          '按实物色卡修正屏幕色值，只影响这一套色卡的显示与配色。'.text.inkSub.f12.mk,
        ),
        container.expanded.child(codes.isEmpty
            ? container.center.child('还没有修正过的色号'.text.inkSub.f14.mk)
            : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 96), children: [
                CandyGroup(children: [
                  for (final code in codes)
                    ListTile(
                      leading: row.min.spacing6.children([
                        _chip(baseByCode[code]?.argb),
                        Icons.arrow_forward.icon.inkSub.s16.mk,
                        _chip(parseHex(overrides[code]!)),
                      ]),
                      title: code.text.ink.f15.bold.mk,
                      subtitle: overrides[code]!.text.inkSub.f13.mk,
                      trailing: container.key(Key('reset-$code')).child(
                            TextButton(
                              onPressed: () =>
                                  ref.read(colorOverrideRepositoryProvider).clear(paletteId, code),
                              child: '恢复默认'.text.mk,
                            ),
                          ),
                    ),
                ]),
              ])),
      ])),
    );
  }

  Widget _chip(int? argb) => argb == null ? container.s24.rounded12.divider.mk : BeadDot(color: Color(argb));

  Future<void> _add(String paletteId, Map<String, PaletteColor> baseByCode) => showDialog<void>(
        context: context,
        builder: (context) => _AddOverrideDialog(
          exists: baseByCode.containsKey,
          onSave: (code, hex) => ref.read(colorOverrideRepositoryProvider).set(paletteId, code, hex),
        ),
      );
}

class _AddOverrideDialog extends StatefulWidget {
  final bool Function(String code) exists;
  final Future<void> Function(String code, String hex) onSave;

  const _AddOverrideDialog({required this.exists, required this.onSave});

  @override
  State<_AddOverrideDialog> createState() => _AddOverrideDialogState();
}

class _AddOverrideDialogState extends State<_AddOverrideDialog> {
  final _code = TextEditingController();
  final _hex = TextEditingController();
  String? _codeError;
  String? _hexError;

  @override
  void dispose() {
    _code.dispose();
    _hex.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final code = _code.text.trim().toUpperCase();
    final hex = _hex.text.trim();
    String? hexError;
    try {
      parseHex(hex);
    } on FormatException {
      hexError = '请输入 6 位十六进制颜色，如 #FFD785';
    }
    setState(() {
      _codeError = widget.exists(code) ? null : '没有这个色号';
      _hexError = hexError;
    });
    if (_codeError != null || _hexError != null) return;
    await widget.onSave(code, hex);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => CandyDialog(
        title: '添加修正',
        content: column.min.spacing12.children([
          TextField(
            key: const Key('override-code'),
            controller: _code,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(labelText: '色号', hintText: '如 A25', errorText: _codeError),
          ),
          TextField(
            key: const Key('override-hex'),
            controller: _hex,
            decoration: InputDecoration(labelText: '实物颜色', hintText: '#FFD785', errorText: _hexError),
          ),
        ]),
        actions: [
          CandyButton(style: CandyButtonStyle.secondary, onPressed: () => Navigator.pop(context), child: '取消'.text.mk),
          CandyButton(style: CandyButtonStyle.primary, onPressed: _save, child: '保存'.text.mk),
        ],
      );
}
