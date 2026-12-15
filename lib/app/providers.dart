import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';

/// App documents directory; overridden in main() and in tests.
final storageRootProvider = Provider<Directory>((ref) => throw UnimplementedError());

/// Opened database; overridden in main() and in tests.
final appDatabaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());
