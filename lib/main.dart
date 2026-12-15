import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'app/router.dart';
import 'data/db/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Layouts are made for a phone held upright.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final root = await getApplicationDocumentsDirectory();
  final db = AppDatabase.open(root);
  runApp(ProviderScope(
    overrides: [
      storageRootProvider.overrideWithValue(root),
      appDatabaseProvider.overrideWithValue(db),
    ],
    child: PinDouApp(router: buildRouter()),
  ));
}
