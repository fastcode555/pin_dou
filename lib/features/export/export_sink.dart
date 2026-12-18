import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/boards/print_plan.dart';

/// A file made for sharing or printing.
class ExportFile {
  final String name;
  final String mimeType;
  final Uint8List bytes;

  const ExportFile(this.name, this.mimeType, this.bytes);
}

/// Where exports leave the app: the system share sheet, the print dialog, the photo library and,
/// on desktop, files.
abstract class ExportSink {
  /// [origin] is the global rect of what was tapped: iPad anchors the share sheet there
  /// and refuses to open it without one.
  Future<void> share(List<ExportFile> files, {Rect? origin});

  Future<void> shareText(String text, {Rect? origin});

  /// Opens the print dialog on [paper], the size [pdf] was laid out for, so
  /// the system does not start on a default paper and scale the pages.
  Future<void> printPdf(ExportFile pdf, {required Paper paper});

  /// Saves each image file, bytes as they are, to the photo library.
  Future<void> saveToGallery(List<ExportFile> files);

  /// Desktop: one file through a save dialog, several into a folder the user picks (same names
  /// there are replaced). Where they went, or null when the user cancelled.
  Future<String?> saveToFiles(List<ExportFile> files);
}

class SystemExportSink implements ExportSink {
  @override
  Future<void> share(List<ExportFile> files, {Rect? origin}) async {
    // Only the latest export is kept: the folder is emptied first.
    final dir = Directory('${(await getTemporaryDirectory()).path}/export');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    final shared = <XFile>[];
    for (final f in files) {
      final file = File('${dir.path}/${f.name}');
      await file.writeAsBytes(f.bytes, flush: true);
      shared.add(XFile(file.path, mimeType: f.mimeType, name: f.name));
    }
    await SharePlus.instance.share(ShareParams(files: shared, sharePositionOrigin: origin));
  }

  @override
  Future<void> shareText(String text, {Rect? origin}) async {
    await SharePlus.instance.share(ShareParams(text: text, sharePositionOrigin: origin));
  }

  @override
  Future<void> printPdf(ExportFile pdf, {required Paper paper}) async {
    await Printing.layoutPdf(
      onLayout: (_) async => pdf.bytes,
      name: pdf.name,
      format: PdfPageFormat(paper.widthMm * PdfPageFormat.mm, paper.heightMm * PdfPageFormat.mm),
      dynamicLayout: false,
    );
  }

  /// `pindou/gallery` `save` with {name, mimeType, bytes}: MediaStore on Android
  /// (Pictures/拼豆图纸), PHPhotoLibrary on iOS. Throws when saving fails.
  static const gallery = MethodChannel('pindou/gallery');

  @override
  Future<void> saveToGallery(List<ExportFile> files) async {
    for (final f in files) {
      await gallery.invokeMethod<void>('save', {'name': f.name, 'mimeType': f.mimeType, 'bytes': f.bytes});
    }
  }

  @override
  Future<String?> saveToFiles(List<ExportFile> files) async {
    if (files.length == 1) {
      final f = files.single;
      final ext = f.name.split('.').last;
      final at = await getSaveLocation(
        suggestedName: f.name,
        acceptedTypeGroups: [XTypeGroup(label: ext.toUpperCase(), extensions: [ext], mimeTypes: [f.mimeType])],
      );
      if (at == null) return null;
      await File(at.path).writeAsBytes(f.bytes, flush: true);
      return at.path;
    }
    final dir = await getDirectoryPath(confirmButtonText: '保存到这里');
    if (dir == null) return null;
    for (final f in files) {
      await File(p.join(dir, f.name)).writeAsBytes(f.bytes, flush: true);
    }
    return dir;
  }
}

final exportSinkProvider = Provider<ExportSink>((_) => SystemExportSink());

/// `'a/b:c'`, `'图纸'`, `'pdf'` → `'a_b_c-图纸.pdf'`: characters that break
/// paths on some system become `_`; a blank name becomes 「拼豆图纸」.
String exportFileName(String projectName, String part, String ext) {
  final name = projectName.replaceAll(RegExp(r'[/\\:*?"<>|\x00-\x1f\x7f]'), '_').trim();
  return '${name.isEmpty ? '拼豆图纸' : name}-$part.$ext';
}
