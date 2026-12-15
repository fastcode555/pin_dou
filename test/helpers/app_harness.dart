import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pin_dou/app/app.dart';
import 'package:pin_dou/app/providers.dart';
import 'package:pin_dou/app/router.dart';
import 'package:pin_dou/data/db/app_database.dart';

/// Temp storage root + in-memory database for tests.
class TestEnv {
  final Directory root = Directory.systemTemp.createTempSync('pindou_test_');
  final AppDatabase db = AppDatabase(NativeDatabase.memory());

  List<Override> get overrides => [
        storageRootProvider.overrideWithValue(root),
        appDatabaseProvider.overrideWithValue(db),
      ];

  Widget app() => ProviderScope(overrides: overrides, child: PinDouApp(router: buildRouter()));

  ProviderContainer container() => ProviderContainer(overrides: overrides);

  Future<void> dispose() async {
    await db.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  }
}
