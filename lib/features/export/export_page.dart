import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tailwind/flutter_tailwind.dart';

import '../common/candy/candy_group.dart';
import '../common/adaptive.dart';
import '../../app/providers.dart';
import '../../core/boards/print_plan.dart';
import '../../core/boards/print_sheets.dart';
import '../../core/boards/usage.dart';
import '../../core/color/palette.dart';
import '../../core/grid/bead_grid.dart';
import '../../data/project_store.dart';
import '../../data/settings_repository.dart';
import '../../platform/platform_caps.dart';
import '../../res/tailwind_ext.dart';
import '../common/format.dart';
import '../project/project_loader.dart';
import 'export_sink.dart';
import 'pattern_pdf.dart';
import 'pattern_image.dart';
import 'usage_text.dart';

/// F9: print the pattern 1:1, share it as a PDF or images, save the images to the photo library (to
/// files on desktop), or share the usage list. Rows the platform cannot do are left out.
class ExportPage extends StatelessWidget {
  final int projectId;

  const ExportPage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) => ProjectLoader(
        key: const Key('page-export'),
        id: projectId,
        builder: (context, detail, palette) => _Export(detail: detail, palette: palette),
      );
}

class _Export extends ConsumerStatefulWidget {
  final ProjectDetail detail;
  final Palette palette;

  const _Export({required this.detail, required this.palette});

  @override
  ConsumerState<_Export> createState() => _ExportState();
}

class _ExportState extends ConsumerState<_Export> {
  bool _mirrored = false;

  /// Format of the images shared or saved.
  _Format _format = _Format.png;

  /// Paper picked on this page; null follows the settings.
  Paper? _paper;

  /// An export is being made: every option and action waits for it.
  bool _busy = false;

  late final Set<String> _empty = emptyBoards(_grid, _info.layout);

  ProjectInfo get _info => widget.detail.info;

  BeadGrid get _grid => widget.detail.grid;

  AppSettings get _settings => ref.read(settingsProvider).valueOrNull ?? AppSettings.defaults;

  ExportSink get _sink => ref.read(exportSinkProvider);

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider).valueOrNull ?? AppSettings.defaults;
    final paper = _paper ?? s.paper;
    final layout = _info.layout;
    final sheets = planSheets(layout, paper, pitchMm: s.pitchMm, mirrored: _mirrored, skip: _empty).length;
    final nothing = _empty.length == layout.boardIds.length;
    final canExport = !_busy && !nothing;
    final caps = ref.watch(platformCapsProvider);
    final share = caps.canShare, files = caps.saveTarget == SaveTarget.files;
    return Scaffold(
      appBar: AppBar(title: '导出'.text.f18.bold.mk),
      body: ContentWidth(child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        if (nothing) container.pt12.child('图纸是空的，没有可导出的内容'.text.danger.f14.mk),
        container.pt12.child(_busy ? container.h4.child(const LinearProgressIndicator()) : container.h4.mk),
        CandyGroup(children: [
          SwitchListTile(
            key: const Key('export-mirror'),
            title: '镜像（左右翻转）'.text.ink.f15.mk,
            value: _mirrored,
            onChanged: _busy ? null : (v) => setState(() => _mirrored = v),
          ),
        ]),
        CandyGroup(title: 'PDF 图纸', children: [
          column.crossStart.ph16.pt12.pb10.spacing8.children([
            row.spacing8.children([
              '纸张'.text.ink.f15.mk,
              for (final p in Paper.values)
                ChoiceChip(
                  key: Key('paper-${p.name}'),
                  label: p.name.toUpperCase().text.mk,
                  selected: paper == p,
                  showCheckmark: false,
                  onSelected: _busy ? null : (_) => setState(() => _paper = p),
                ),
            ]),
            '钉距 ${s.pitchMm.toStringAsFixed(2)} mm · $sheets 页图纸 + 缩略图和用量清单'.text.inkSub.f13.mk,
          ]),
          _action('export-print', Icons.print_outlined, '打印', canExport, (_) => _print()),
          if (share) _action('export-pdf', Icons.picture_as_pdf_outlined, '分享 PDF', canExport, _sharePdf),
          if (files) _action('save-pdf', Icons.save_alt, '保存 PDF 到文件…', canExport, (_) => _savePdf()),
        ]),
        CandyGroup(title: '图片', children: [
          row.ph16.pv10.spacing8.children([
            '图片格式'.text.ink.f15.mk,
            for (final f in _Format.values)
              ChoiceChip(
                key: Key('image-format-${f.name}'),
                label: f.name.toUpperCase().text.mk,
                selected: _format == f,
                showCheckmark: false,
                onSelected: _busy ? null : (_) => setState(() => _format = f),
              ),
          ]),
          if (share) _action('export-image', Icons.image_outlined, '分享整张图', canExport, (o) => _shareWhole(o)),
          _action('save-image', Icons.save_alt, files ? '保存整张图到文件…' : '保存整张图到相册', canExport,
              (_) => _saveWhole(files: files)),
          if (share)
            _action('export-board-images', Icons.grid_view, '分享每块板', canExport, (o) => _shareBoards(o)),
          _action('save-board-images', Icons.save_alt, files ? '保存每块板到文件夹…' : '保存每块板到相册', canExport,
              (_) => _saveBoards(files: files)),
        ]),
        CandyGroup(title: '用量清单', children: [
          _action('export-copy-usage', Icons.copy_outlined, '复制用量清单', !_busy, (_) => _copyUsage()),
          if (share) _action('export-share-usage', Icons.share_outlined, '分享用量清单', !_busy, _shareUsage),
        ]),
      ])),
    );
  }

  /// A row whose [job] gets the row's global rect, for the share sheet to point at.
  Widget _action(String key, IconData icon, String title, bool enabled, Future<void> Function(Rect? origin) job) =>
      Builder(
        builder: (row) => ListTile(
          key: Key(key),
          leading: Icon(icon),
          title: title.text.f15.mk,
          enabled: enabled,
          onTap: () => _run(() => job(_rectOf(row))),
        ),
      );

  static Rect? _rectOf(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
  }

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) _say('导出失败：${e is PlatformException ? e.message ?? e.code : e}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _say(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: message.text.mk));

  Future<ExportFile> _pdf(Paper paper) async {
    final s = _settings;
    final font = await rootBundle.load('assets/fonts/DroidSansFallback.ttf');
    final bytes = await _buildPdf(PdfRequest(
      grid: _grid,
      palette: widget.palette,
      layout: _info.layout,
      paper: paper,
      pitchMm: s.pitchMm,
      shrinkPct: s.shrinkPct,
      mirrored: _mirrored,
      title: _info.name,
      cjkFont: font.buffer.asUint8List(font.offsetInBytes, font.lengthInBytes),
    ));
    return ExportFile(exportFileName(_info.name, '图纸', 'pdf'), 'application/pdf', bytes);
  }

  /// On another isolate, as a large pattern takes seconds. Static, so the
  /// closure sent there holds the request and nothing of the page.
  static Future<Uint8List> _buildPdf(PdfRequest r) => Isolate.run(() => buildPatternPdf(r));

  Future<void> _print() async {
    final paper = _paper ?? _settings.paper;
    final pdf = await _pdf(paper);
    if (mounted) await _sink.printPdf(pdf, paper: paper);
  }

  Future<void> _sharePdf(Rect? origin) async {
    final pdf = await _pdf(_paper ?? _settings.paper);
    if (mounted) await _sink.share([pdf], origin: origin);
  }

  /// One image of [region] in [format], titled with [part].
  Future<ExportFile> _image(_Format format, GridRect region, int cellPx, String part,
      {int boardEvery = 0, int numberEvery = 0}) async {
    final image = await renderPatternImage(
      grid: _grid,
      palette: widget.palette,
      region: region,
      cellPx: cellPx,
      mirrored: _mirrored,
      boardEvery: boardEvery,
      numberEvery: numberEvery,
      title: _pngTitle(part),
    );
    try {
      final bytes = format == _Format.png ? await encodePng(image) : await encodeJpg(image);
      return ExportFile(exportFileName(_info.name, part, format.name), format.mimeType, bytes);
    } finally {
      image.dispose();
    }
  }

  Future<ExportFile> _wholeImage() {
    final g = _grid;
    return _image(_format, GridRect(0, 0, g.width, g.height), wholePatternCellPx(g.width, g.height), '全图',
        boardEvery: _info.board.pegs,
        numberEvery: _settings.rulerNumbering == RulerNumbering.perBoard ? _info.board.pegs : 0);
  }

  /// One image per non-empty board; null when the page went away meanwhile.
  Future<List<ExportFile>?> _boardImages() async {
    final layout = _info.layout;
    final files = <ExportFile>[];
    for (final board in layout.boardIds) {
      if (_empty.contains(board)) continue;
      files.add(await _image(_format, layout.rectOf(board), 32, board));
      if (!mounted) return null;
    }
    return files;
  }

  Future<void> _shareWhole(Rect? origin) async {
    final file = await _wholeImage();
    if (mounted) await _sink.share([file], origin: origin);
  }

  Future<void> _shareBoards(Rect? origin) async {
    final files = await _boardImages();
    if (files != null) await _sink.share(files, origin: origin);
  }

  /// To the photo library, or with [files] through a save dialog (nothing said when cancelled).
  Future<void> _saveWhole({required bool files}) async {
    final file = await _wholeImage();
    if (!mounted) return;
    if (!files) {
      await _sink.saveToGallery([file]);
      if (mounted) _say('已保存到相册');
      return;
    }
    final at = await _sink.saveToFiles([file]);
    if (at != null && mounted) _say('已保存到 $at');
  }

  Future<void> _saveBoards({required bool files}) async {
    final images = await _boardImages();
    if (images == null) return;
    if (!files) {
      await _sink.saveToGallery(images);
      if (mounted) _say('已保存 ${images.length} 张图到相册');
      return;
    }
    final at = await _sink.saveToFiles(images);
    if (at != null && mounted) _say('已保存 ${images.length} 张图到 $at');
  }

  Future<void> _savePdf() async {
    final pdf = await _pdf(_paper ?? _settings.paper);
    if (!mounted) return;
    final at = await _sink.saveToFiles([pdf]);
    if (at != null && mounted) _say('已保存到 $at');
  }

  String _pngTitle(String part) => '${_info.name} · $part${_mirrored ? ' · 镜像' : ''}';

  String _usageText() {
    final s = _settings, info = _info;
    return usageText(
      title: info.name,
      boardSummary: formatBoardSummary(
          board: info.board, cols: info.cols, rows: info.rows, pitchMm: s.pitchMm, shrinkPct: s.shrinkPct),
      rows: usageRows(_grid.counts(), widget.palette),
    );
  }

  Future<void> _copyUsage() async {
    await Clipboard.setData(ClipboardData(text: _usageText()));
    if (mounted) _say('已复制用量清单');
  }

  Future<void> _shareUsage(Rect? origin) => _sink.shareText(_usageText(), origin: origin);
}

/// Image formats offered for sharing and saving. For these flat-color patterns PNG is
/// exact and usually smaller; JPG is there for apps that only take JPG.
enum _Format {
  png('image/png'),
  jpg('image/jpeg');

  final String mimeType;

  const _Format(this.mimeType);
}
