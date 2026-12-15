import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

/// A bead pattern project. File columns hold names relative to the
/// project's directory (`<root>/projects/<id>/`), never absolute paths.
class Projects extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get paletteId => text()();
  IntColumn get boardPegs => integer()();
  IntColumn get cols => integer()();
  IntColumn get rows => integer()();
  TextColumn get paramsJson => text()();
  TextColumn get compositionJson => text()();
  BoolColumn get hasManualEdits => boolean().withDefault(const Constant(false))();
  TextColumn get progressJson => text().withDefault(const Constant('{}'))();
  TextColumn get sourceFile => text()();
  TextColumn get maskFile => text().nullable()();
  TextColumn get gridFile => text()();
  TextColumn get thumbnailFile => text()();
}

class InventoryItems extends Table {
  TextColumn get paletteId => text()();
  TextColumn get code => text()();
  BoolColumn get owned => boolean()();

  /// null = owned without counting.
  IntColumn get count => integer().nullable()();

  @override
  Set<Column> get primaryKey => {paletteId, code};
}

class ColorOverrides extends Table {
  TextColumn get paletteId => text()();
  TextColumn get code => text()();
  TextColumn get hex => text()();

  @override
  Set<Column> get primaryKey => {paletteId, code};
}

class SettingsEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Projects, InventoryItems, ColorOverrides, SettingsEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.open(Directory root) => AppDatabase(
      NativeDatabase.createInBackground(File(p.join(root.path, 'pindou.sqlite'))));

  @override
  int get schemaVersion => 1;
}
