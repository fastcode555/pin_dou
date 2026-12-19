import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pin_dou/app/app.dart';
import 'package:pin_dou/app/providers.dart';
import 'package:pin_dou/app/router.dart';
import 'package:pin_dou/core/imaging/generation.dart';
import 'package:pin_dou/data/db/app_database.dart';
import 'package:pin_dou/core/boards/print_plan.dart';
import 'package:pin_dou/core/imaging/raster.dart';
import 'package:pin_dou/features/bead/screen_awake.dart';
import 'package:pin_dou/features/export/export_sink.dart';
import 'package:pin_dou/features/import/image_importer.dart';
import 'package:pin_dou/platform/platform_caps.dart';
import 'package:pin_dou/platform/subject_segmenter.dart';

/// Temp storage root + in-memory database for tests.
class TestEnv {
  /// Replaces the photo picker; null keeps the real one (never reached in tests).
  final ImageImporter? importer;

  /// Replaces the default synchronous [DirectGridGenerator] override.
  final Override? generatorOverride;

  /// What the platform can do; a phone's unless given.
  final PlatformCaps caps;

  /// Replaces the work started after the first frame; none unless given.
  final Future<void> Function()? startupTasks;

  /// Runs the real startup work (sample works, thumbnail redraw) instead of none.
  final bool seedSamples;

  TestEnv({this.importer, this.generatorOverride, PlatformCaps? caps, this.startupTasks, this.seedSamples = false})
      : caps = caps ?? PlatformCaps.of(TargetPlatform.android) {
    // rootBundle caches asset futures globally; one created in an earlier test's fake-async
    // zone never completes in the next test.
    rootBundle.clear();
  }

  final Directory root = Directory.systemTemp.createTempSync('pindou_test_');
  // closeStreamsSynchronously: otherwise db.close() waits on fake-async timers in widget tests.
  final AppDatabase db = _openDb();

  /// Stands in for the wake lock, which has no platform side in tests.
  final FakeScreenAwake screenAwake = FakeScreenAwake();

  /// Collects what would go to the share sheet or the print dialog.
  final FakeExportSink exports = FakeExportSink();

  /// Stands in for Vision / the bundled model: available, finds no subject until told.
  final FakeSubjectSegmenter segmenter = FakeSubjectSegmenter();

  static AppDatabase _openDb() {
    // Every test gets its own in-memory database; the multi-instance warning does not apply.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    return AppDatabase(
      DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
    );
  }

  List<Override> get overrides => [
        storageRootProvider.overrideWithValue(root),
        appDatabaseProvider.overrideWithValue(db),
        generatorOverride ?? gridGeneratorProvider.overrideWithValue(DirectGridGenerator()),
        screenAwakeProvider.overrideWithValue(screenAwake),
        exportSinkProvider.overrideWithValue(exports),
        subjectSegmenterProvider.overrideWithValue(segmenter),
        platformCapsProvider.overrideWithValue(caps),
        if (!seedSamples) startupTasksProvider.overrideWithValue(startupTasks ?? () async {}),
        if (importer != null) imageImporterProvider.overrideWithValue(importer!),
      ];

  Widget app() => ProviderScope(overrides: overrides, child: PinDouApp(router: buildRouter()));

  ProviderContainer container() => ProviderContainer(overrides: overrides);

  Future<void> dispose() async {
    await db.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  }
}

class FakeScreenAwake implements ScreenAwake {
  bool awake = false;

  @override
  Future<void> enable() async => awake = true;

  @override
  Future<void> disable() async => awake = false;
}

class FakeExportSink implements ExportSink {
  final shared = <List<ExportFile>>[];
  final texts = <String>[];
  final printed = <({ExportFile pdf, Paper paper})>[];

  /// Each call's files saved to the photo library.
  final saved = <List<ExportFile>>[];

  /// Each call's files saved through a save dialog.
  final filed = <List<ExportFile>>[];

  /// Where the save dialog puts them; null as if the user cancelled.
  String? saveLocation = '/导出';

  /// The anchor passed with each share or text share, in call order.
  final origins = <Rect?>[];

  /// Thrown by every call when set, as a failing share sheet or printer would.
  Object? error;

  @override
  Future<void> share(List<ExportFile> files, {Rect? origin}) async {
    shared.add(_check(files));
    origins.add(origin);
  }

  @override
  Future<void> shareText(String text, {Rect? origin}) async {
    texts.add(_check(text));
    origins.add(origin);
  }

  @override
  Future<void> printPdf(ExportFile pdf, {required Paper paper}) async => printed.add((pdf: _check(pdf), paper: paper));

  @override
  Future<void> saveToGallery(List<ExportFile> files) async => saved.add(_check(files));

  @override
  Future<String?> saveToFiles(List<ExportFile> files) async {
    filed.add(_check(files));
    return saveLocation;
  }

  T _check<T>(T value) => error == null ? value : throw error!;
}

extension ChineseBack on WidgetTester {
  /// Taps the app bar's back button. [WidgetTester.pageBack] looks for the
  /// English 'Back' tooltip, and the app is localized to Chinese.
  Future<void> tapBack() => tap(find.byTooltip('返回'));
}

class FakeSubjectSegmenter implements SubjectSegmenter {
  bool isAvailable = true;

  /// The answer for an image; null (no subject) when unset.
  Uint8List? Function(RgbaImage img)? mask;

  /// Thrown by [foregroundMask] when set, as a failing model would.
  Object? error;

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<Uint8List?> foregroundMask(RgbaImage img) async {
    if (error != null) throw error!;
    return mask?.call(img);
  }
}

extension WindowSize on WidgetTester {
  /// Makes the window [size] logical pixels (at 1:1), as [MediaQuery] reports it; restored after the test.
  void setWindowSize(Size size) {
    view.physicalSize = size;
    view.devicePixelRatio = 1;
    addTearDown(view.reset);
  }
}
