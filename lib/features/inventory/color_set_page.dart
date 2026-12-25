import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../../app/providers.dart';
import '../../core/color/color_set.dart';
import '../../core/color/palette.dart';
import '../../data/palette_repository.dart';
import '../../data/settings_repository.dart';
import '../../res/tailwind_ext.dart';
import '../common/adaptive.dart';
import '../common/candy/bead_swatch.dart';
import '../common/candy/candy_button.dart';
import '../common/candy/candy_choices.dart';
import '../common/candy/candy_dialog.dart';
import '../common/format.dart';

const _nameError = '请给色库起个名字（不超过 20 个字）';

/// Makes ([setId] null) or edits a color set: its name, its palette and the beads in it, tapped one by one
/// or pasted as a list of codes. Changes are kept only on 保存; leaving with changes asks first.
class ColorSetPage extends ConsumerStatefulWidget {
  final int? setId;

  const ColorSetPage({super.key, this.setId});

  @override
  ConsumerState<ColorSetPage> createState() => _ColorSetPageState();
}

class _ColorSetPageState extends ConsumerState<ColorSetPage> {
  final _name = TextEditingController();
  String? _paletteId;
  List<String> _codes = const [];
  bool _loaded = false;
  bool _dirty = false;
  bool _pickedOnly = false;
  bool _leaving = false;
  String? _nameErrorText;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Fills the form once: from the stored set, or with a blank one on the default palette.
  void _load(List<ColorSet> sets, AppSettings settings) {
    if (_loaded) return;
    _loaded = true;
    final set = sets.where((s) => s.id == widget.setId).firstOrNull;
    _name.text = set?.name ?? '新色库';
    _paletteId = set?.paletteId ?? settings.defaultPaletteId;
    _codes = set?.codes ?? const [];
  }

  void _change(VoidCallback f) => setState(() {
        f();
        _dirty = true;
      });

  void _toggle(String code) =>
      _change(() => _codes = _codes.contains(code) ? [for (final c in _codes) if (c != code) c] : [..._codes, code]);

  Future<void> _paste(Palette palette) async {
    final text = await showDialog<String>(context: context, builder: (_) => const _PasteDialog());
    if (text == null || !mounted) return;
    final codes = parseBeadCodes(text);
    final known = {for (final c in palette.colors) c.code};
    final added = [for (final c in codes) if (known.contains(c) && !_codes.contains(c)) c];
    final unknown = [for (final c in codes) if (!known.contains(c)) c];
    _change(() => _codes = [..._codes, ...added]);
    _say('加了 ${added.length} 种${unknown.isEmpty ? '' : '；不认识：${unknown.join('、')}'}');
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || name.length > 20) {
      setState(() => _nameErrorText = _nameError);
      return;
    }
    final repo = ref.read(colorSetRepositoryProvider);
    final id = widget.setId;
    final existing = (ref.read(colorSetsProvider).valueOrNull ?? const []).where((s) => s.id == id).firstOrNull;
    if (existing == null) {
      await repo.create(name: name, paletteId: _paletteId!, codes: _codes);
    } else {
      await repo.save(existing.copyWith(name: name, paletteId: _paletteId, codes: _codes));
    }
    _leave();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => CandyDialog(
        title: '删除色库',
        content: '删除「${_name.text.trim()}」？已经做好的图纸不受影响。'.text.ink.f15.center.mk,
        actions: [
          CandyButton(
              style: CandyButtonStyle.secondary, onPressed: () => Navigator.pop(context, false), child: '取消'.text.mk),
          CandyButton(
              style: CandyButtonStyle.danger, onPressed: () => Navigator.pop(context, true), child: '删除'.text.mk),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(colorSetRepositoryProvider).delete(widget.setId!);
    _leave();
  }

  void _leave() {
    if (!mounted) return;
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  Future<void> _askLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => CandyDialog(
        title: '放弃这次修改？',
        actions: [
          CandyButton(
              style: CandyButtonStyle.secondary,
              onPressed: () => Navigator.pop(context, false),
              child: '继续编辑'.text.mk),
          CandyButton(
              style: CandyButtonStyle.danger, onPressed: () => Navigator.pop(context, true), child: '放弃'.text.mk),
        ],
      ),
    );
    if (ok == true) _leave();
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: message.text.mk));

  @override
  Widget build(BuildContext context) {
    final sets = ref.watch(colorSetsProvider).valueOrNull;
    final settings = ref.watch(settingsProvider).valueOrNull;
    if (sets != null && settings != null) _load(sets, settings);
    final paletteId = _paletteId;
    final palette = paletteId == null ? null : ref.watch(paletteProvider(paletteId)).valueOrNull;
    final picked = _codes.toSet();
    final known = palette == null ? 0 : palette.colors.where((c) => picked.contains(c.code)).length;
    final visible = palette == null
        ? const <PaletteColor>[]
        : [for (final c in palette.colors) if (!_pickedOnly || picked.contains(c.code)) c];

    return PopScope(
      canPop: !_dirty || _leaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: (widget.setId == null ? '新建色库' : '编辑色库').text.f18.bold.mk,
          actions: [
            if (widget.setId != null)
              IconButton(
                key: const Key('delete-color-set'),
                tooltip: '删除色库',
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
          ],
        ),
        body: ContentWidth(
          child: !_loaded || palette == null
              ? container.center.child(const CircularProgressIndicator())
              : column.crossStretch.children([
                  container.ph16.pt8.child(TextField(
                    key: const Key('color-set-name'),
                    controller: _name,
                    maxLength: 20,
                    decoration: InputDecoration(labelText: '名字', errorText: _nameErrorText, counterText: ''),
                    onChanged: (_) => _change(() => _nameErrorText = null),
                  )),
                  container.ph16.pt12.child(CandyChoices<String>(
                    options: [for (final id in paletteIds) (id, paletteLabel(id))],
                    selected: paletteId!,
                    onSelected: (id) => _change(() => _paletteId = id),
                  )),
                  container.ph16.pt12.child(row.spacing8.children([
                    container.expanded.child('已选 $known 色'.text.ink.f15.bold.mk),
                    FilterChip(
                      label: '只看已选'.text.mk,
                      selected: _pickedOnly,
                      onSelected: (v) => setState(() => _pickedOnly = v),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _paste(palette),
                      icon: const Icon(Icons.playlist_add, size: 20),
                      label: '批量添加色号'.text.mk,
                    ),
                  ])),
                  container.expanded.child(
                    gridview.crossAxisCount6.ratio75.p16.crossSpacing8.mainSpacing8.dataBuilder<PaletteColor>(
                      visible,
                      (context, index, c) => BeadSwatch(
                        key: Key('pick-${c.code}'),
                        checkKey: Key('picked-${c.code}'),
                        color: c,
                        checked: picked.contains(c.code),
                        label: c.code,
                        onTap: () => _toggle(c.code),
                      ),
                    ),
                  ),
                  container.ph16.pb16.child(CandyButton(expand: true, onPressed: _save, child: '保存'.text.mk)),
                ]),
        ),
      ),
    );
  }
}

/// A box to paste or type bead codes into; returns the text, or null when cancelled.
class _PasteDialog extends StatefulWidget {
  const _PasteDialog();

  @override
  State<_PasteDialog> createState() => _PasteDialogState();
}

class _PasteDialogState extends State<_PasteDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CandyDialog(
        title: '批量添加色号',
        content: TextField(
          controller: _text,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(hintText: '如：H4 H7 D7 B5，用空格、逗号或换行隔开'),
        ),
        actions: [
          CandyButton(style: CandyButtonStyle.secondary, onPressed: () => Navigator.pop(context), child: '取消'.text.mk),
          CandyButton(onPressed: () => Navigator.pop(context, _text.text), child: '添加'.text.mk),
        ],
      );
}
