import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../../core/imaging/generation.dart';
import '../../core/imaging/raster.dart';
import '../../res/tailwind_ext.dart';
import '../common/adaptive.dart';
import '../common/candy/bead_art.dart';
import '../common/candy/candy_button.dart';
import '../common/format.dart';
import '../common/image_codec.dart';
import '../common/name_dialog.dart';
import '../create/discard_dialog.dart';
import '../create/draft.dart';
import '../create/no_draft_view.dart';
import 'allowed_colors.dart';
import 'compare_view.dart';
import 'param_panel.dart';

/// F4/F5: the pattern regenerates in the background as parameters change;
/// 保存 stores it as a new project or over the one being re-tuned.

class GeneratePage extends ConsumerStatefulWidget {
  /// 'size' when reached from the size step, which back returns to.
  final String? from;

  const GeneratePage({super.key, this.from});

  @override
  ConsumerState<GeneratePage> createState() => _GeneratePageState();
}

class _GeneratePageState extends ConsumerState<GeneratePage> {
  late final GenerationScheduler _scheduler;
  late final StreamSubscription<GenerationState> _sub;

  /// Newest request handed to the scheduler.
  GenerateRequest? _sent;

  /// Keeps the page drawn while it pops after the draft was cleared.
  Draft? _lastDraft;

  RgbaImage? _originalFor;
  ui.Image? _original;
  BeadGrid? _patternFor;
  ui.Image? _pattern;

  /// Whether [_pattern] is the first result, which [CompareView] reveals.
  bool _reveal = false;

  /// The request [_pattern] was generated from.
  GenerateRequest? _patternRequest;

  bool _saving = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    // Listening keeps the shared generator alive while this page is open.
    final generator = ref.listenManual(gridGeneratorProvider, (_, __) {});
    _scheduler = GenerationScheduler(generator.read());
    _sub = _scheduler.states.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    _scheduler.dispose();
    _original?.dispose();
    _pattern?.dispose();
    super.dispose();
  }

  /// Sends a request when the draft's inputs changed; returns the newest
  /// request, or null while the palette (or the inventory it needs) loads, or
  /// while there is nothing to draw with (the status line says why).
  GenerateRequest? _sync(Draft d, Palette? palette, AllowedColors? allowed) {
    if (palette == null || allowed == null || allowed.problem != null) return null;
    final layout = d.layout;
    final r = GenerateRequest(
      source: d.source,
      composition: d.composition,
      gridWidth: layout.gridWidth,
      gridHeight: layout.gridHeight,
      palette: palette,
      params: d.params,
      allowedIndices: allowed.indices,
    );
    final sent = _sent;
    if (sent != null && _sameInputs(sent, r)) return sent;
    _sent = r;
    _scheduler.request(r);
    return r;
  }

  static bool _sameInputs(GenerateRequest a, GenerateRequest b) =>
      identical(a.source, b.source) &&
      identical(a.palette, b.palette) &&
      a.composition == b.composition &&
      a.gridWidth == b.gridWidth &&
      a.gridHeight == b.gridHeight &&
      a.params == b.params &&
      listEquals(a.allowedIndices, b.allowedIndices);

  void _ensureOriginal(RgbaImage source) {
    if (identical(source, _originalFor)) return;
    _originalFor = source;
    rgbaToUiImage(source).then((img) {
      if (!mounted || !identical(source, _originalFor)) {
        img.dispose();
        return;
      }
      setState(() {
        _original?.dispose();
        _original = img;
      });
    });
  }

  void _ensurePattern(GenerationState st) {
    final g = st.grid, r = st.gridRequest;
    if (g == null || r == null || identical(g, _patternFor)) return;
    _patternFor = g;
    final cellPx = math.max(4, math.min(24, 960 ~/ math.max(g.width, g.height)));
    renderBeadImage(g, r.palette, cellPx: cellPx).then((img) {
      if (!mounted || !identical(g, _patternFor)) {
        img.dispose();
        return;
      }
      setState(() {
        // Only the first result rolls out row by row; later ones fade in.
        _reveal = _pattern == null;
        _pattern?.dispose();
        _pattern = img;
        _patternRequest = r;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(draftProvider) ?? _lastDraft;
    if (d == null) return const NoDraftView();
    _lastDraft = d;
    final paletteAsync = ref.watch(paletteProvider(d.paletteId));
    final inventory = ref.watch(inventoryProvider(d.paletteId)).valueOrNull;
    final sets = ref.watch(colorSetsProvider).valueOrNull;
    // A set deleted since the draft chose it leaves the whole palette.
    final set = sets?.where((s) => s.id == d.colorSetId && s.paletteId == d.paletteId).firstOrNull;
    final palette = paletteAsync.valueOrNull;
    final AllowedColors? allowed = palette == null ||
            (d.colorSetId != null && sets == null) ||
            (d.params.onlyOwned && inventory == null)
        ? null
        : allowedColors(palette, set: set, inventory: inventory, onlyOwned: d.params.onlyOwned);
    final request = _sync(d, palette, allowed);
    _ensureOriginal(d.source);
    final st = _scheduler.current;
    _ensurePattern(st);

    // A re-tuned project saves only once something changed.
    final canSave = request != null &&
        st.grid != null &&
        !st.busy &&
        identical(st.gridRequest, request) &&
        !_saving &&
        (d.projectId == null || d.dirty);
    final shown = _patternRequest;
    final layout = d.layout;
    final notifier = ref.read(draftProvider.notifier);

    Widget compare(double maxHeight) => CompareView(
          key: const Key('compare-view'),
          original: _original,
          srcW: d.source.width,
          srcH: d.source.height,
          composition: shown?.composition ?? d.composition,
          pattern: _pattern,
          gridW: shown?.gridWidth ?? layout.gridWidth,
          gridH: shown?.gridHeight ?? layout.gridHeight,
          maxHeight: maxHeight,
          reveal: _reveal,
        );
    final progress = st.busy ? container.h2.child(const LinearProgressIndicator(minHeight: 2)) : container.h2.mk;
    final status = _status(st, paletteAsync, problem: allowed?.problem);
    final params = ParamPanel(
      params: d.params,
      paletteId: d.paletteId,
      colorSets: sets ?? const [],
      colorSetId: set?.id,
      ownedCount: inventory?.values.where((e) => e.owned).length,
      onChanged: notifier.setParams,
      onPaletteChanged: notifier.setPalette,
      onColorSetChanged: notifier.setColorSet,
      onNothingOwned: () => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: nothingOwnedHint.text.mk)),
    );
    final save = CandyButton(expand: true, onPressed: canSave ? () => _save(d, st) : null, child: '保存'.text.mk);
    final wide = isWide(context);

    return PopScope(
      canPop: !_saving && (widget.from == 'size' || !d.dirty || _leaving),
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop, d),
      child: Scaffold(
        appBar: AppBar(
          title: (d.name ?? '生成图纸').text.f18.bold.mk,
          actions: [
            TextButton(
              onPressed: _saving ? null : () => context.push('/create/size?from=generate'),
              child: '尺寸'.text.mk,
            ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: _saving,
          child: wide
              ? TwoPane(
                  main: column.crossStretch.children([
                    progress,
                    container.expanded.child(LayoutBuilder(
                      builder: (context, box) => column.center.crossStretch.p24.spacing12.children([
                        compare(box.maxHeight - 80),
                        status,
                      ]),
                    )),
                  ]),
                  side: column.crossStretch.children([
                    container.expanded.child(SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: params,
                    )),
                    container.ph16.pv12.child(save),
                  ]),
                )
              : column.crossStretch.children([
                  progress,
                  container.ph16.pt10.child(compare(320)),
                  container.ph16.pt8.child(status),
                  container.expanded.child(SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: params,
                  )),
                ]),
        ),
        bottomNavigationBar: wide ? null : SafeArea(child: container.ph16.pv8.child(save)),
      ),
    );
  }

  Widget _status(GenerationState st, AsyncValue<Palette> palette, {required String? problem}) {
    if (palette.hasError) return '色卡加载失败：${palette.error}'.text.danger.f13.mk;
    if (problem != null) return problem.text.danger.f13.mk;
    final error = st.error;
    if (error != null && !st.busy) return error.text.danger.f13.mk;
    final g = st.grid;
    if (g == null) return '正在生成…'.text.inkSub.f13.mk;
    return '用了 ${g.usedIndices.length} 种颜色 · 共 ${formatThousands(g.filledCount)} 颗'.text.ink.f14.mk;
  }

  Future<void> _save(Draft d, GenerationState st) async {
    final grid = st.grid!, palette = st.gridRequest!.palette;
    String? name;
    if (d.projectId == null) {
      name = await showNameDialog(context, title: '作品名称', initial: defaultProjectName(DateTime.now()));
      if (name == null || !mounted) return;
    }
    setState(() => _saving = true);
    final notifier = ref.read(draftProvider.notifier);
    final int id;
    try {
      id = await notifier.save(grid: grid, palette: palette, name: name);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: '保存失败：$e'.text.mk));
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    _leaving = true;
    context.go('/projects/$id');
    notifier.clear();
    messenger.showSnackBar(SnackBar(content: '已保存'.text.mk));
  }

  Future<void> _onPop(bool didPop, Draft d) async {
    final notifier = ref.read(draftProvider.notifier);
    if (didPop) {
      // Left the flow without saving (nothing to lose): drop the draft, but
      // not inside the navigator's update.
      if (widget.from != 'size' && !_leaving) scheduleMicrotask(notifier.clear);
      return;
    }
    if (_saving) return;
    final discard = await confirmDiscard(context, isNew: d.projectId == null);
    if (!discard || !mounted) return;
    _leaving = true;
    Navigator.of(context).pop();
    notifier.clear();
  }
}
