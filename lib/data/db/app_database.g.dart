// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProjectsTable extends Projects with TableInfo<$ProjectsTable, Project> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _paletteIdMeta =
      const VerificationMeta('paletteId');
  @override
  late final GeneratedColumn<String> paletteId = GeneratedColumn<String>(
      'palette_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _boardPegsMeta =
      const VerificationMeta('boardPegs');
  @override
  late final GeneratedColumn<int> boardPegs = GeneratedColumn<int>(
      'board_pegs', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _colsMeta = const VerificationMeta('cols');
  @override
  late final GeneratedColumn<int> cols = GeneratedColumn<int>(
      'cols', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _rowsMeta = const VerificationMeta('rows');
  @override
  late final GeneratedColumn<int> rows = GeneratedColumn<int>(
      'rows', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _paramsJsonMeta =
      const VerificationMeta('paramsJson');
  @override
  late final GeneratedColumn<String> paramsJson = GeneratedColumn<String>(
      'params_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _compositionJsonMeta =
      const VerificationMeta('compositionJson');
  @override
  late final GeneratedColumn<String> compositionJson = GeneratedColumn<String>(
      'composition_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _hasManualEditsMeta =
      const VerificationMeta('hasManualEdits');
  @override
  late final GeneratedColumn<bool> hasManualEdits = GeneratedColumn<bool>(
      'has_manual_edits', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("has_manual_edits" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _progressJsonMeta =
      const VerificationMeta('progressJson');
  @override
  late final GeneratedColumn<String> progressJson = GeneratedColumn<String>(
      'progress_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('{}'));
  static const VerificationMeta _sourceFileMeta =
      const VerificationMeta('sourceFile');
  @override
  late final GeneratedColumn<String> sourceFile = GeneratedColumn<String>(
      'source_file', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _maskFileMeta =
      const VerificationMeta('maskFile');
  @override
  late final GeneratedColumn<String> maskFile = GeneratedColumn<String>(
      'mask_file', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _gridFileMeta =
      const VerificationMeta('gridFile');
  @override
  late final GeneratedColumn<String> gridFile = GeneratedColumn<String>(
      'grid_file', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _thumbnailFileMeta =
      const VerificationMeta('thumbnailFile');
  @override
  late final GeneratedColumn<String> thumbnailFile = GeneratedColumn<String>(
      'thumbnail_file', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        createdAt,
        updatedAt,
        paletteId,
        boardPegs,
        cols,
        rows,
        paramsJson,
        compositionJson,
        hasManualEdits,
        progressJson,
        sourceFile,
        maskFile,
        gridFile,
        thumbnailFile
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'projects';
  @override
  VerificationContext validateIntegrity(Insertable<Project> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('palette_id')) {
      context.handle(_paletteIdMeta,
          paletteId.isAcceptableOrUnknown(data['palette_id']!, _paletteIdMeta));
    } else if (isInserting) {
      context.missing(_paletteIdMeta);
    }
    if (data.containsKey('board_pegs')) {
      context.handle(_boardPegsMeta,
          boardPegs.isAcceptableOrUnknown(data['board_pegs']!, _boardPegsMeta));
    } else if (isInserting) {
      context.missing(_boardPegsMeta);
    }
    if (data.containsKey('cols')) {
      context.handle(
          _colsMeta, cols.isAcceptableOrUnknown(data['cols']!, _colsMeta));
    } else if (isInserting) {
      context.missing(_colsMeta);
    }
    if (data.containsKey('rows')) {
      context.handle(
          _rowsMeta, rows.isAcceptableOrUnknown(data['rows']!, _rowsMeta));
    } else if (isInserting) {
      context.missing(_rowsMeta);
    }
    if (data.containsKey('params_json')) {
      context.handle(
          _paramsJsonMeta,
          paramsJson.isAcceptableOrUnknown(
              data['params_json']!, _paramsJsonMeta));
    } else if (isInserting) {
      context.missing(_paramsJsonMeta);
    }
    if (data.containsKey('composition_json')) {
      context.handle(
          _compositionJsonMeta,
          compositionJson.isAcceptableOrUnknown(
              data['composition_json']!, _compositionJsonMeta));
    } else if (isInserting) {
      context.missing(_compositionJsonMeta);
    }
    if (data.containsKey('has_manual_edits')) {
      context.handle(
          _hasManualEditsMeta,
          hasManualEdits.isAcceptableOrUnknown(
              data['has_manual_edits']!, _hasManualEditsMeta));
    }
    if (data.containsKey('progress_json')) {
      context.handle(
          _progressJsonMeta,
          progressJson.isAcceptableOrUnknown(
              data['progress_json']!, _progressJsonMeta));
    }
    if (data.containsKey('source_file')) {
      context.handle(
          _sourceFileMeta,
          sourceFile.isAcceptableOrUnknown(
              data['source_file']!, _sourceFileMeta));
    } else if (isInserting) {
      context.missing(_sourceFileMeta);
    }
    if (data.containsKey('mask_file')) {
      context.handle(_maskFileMeta,
          maskFile.isAcceptableOrUnknown(data['mask_file']!, _maskFileMeta));
    }
    if (data.containsKey('grid_file')) {
      context.handle(_gridFileMeta,
          gridFile.isAcceptableOrUnknown(data['grid_file']!, _gridFileMeta));
    } else if (isInserting) {
      context.missing(_gridFileMeta);
    }
    if (data.containsKey('thumbnail_file')) {
      context.handle(
          _thumbnailFileMeta,
          thumbnailFile.isAcceptableOrUnknown(
              data['thumbnail_file']!, _thumbnailFileMeta));
    } else if (isInserting) {
      context.missing(_thumbnailFileMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Project map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Project(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      paletteId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}palette_id'])!,
      boardPegs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}board_pegs'])!,
      cols: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}cols'])!,
      rows: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rows'])!,
      paramsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}params_json'])!,
      compositionJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}composition_json'])!,
      hasManualEdits: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}has_manual_edits'])!,
      progressJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}progress_json'])!,
      sourceFile: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source_file'])!,
      maskFile: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mask_file']),
      gridFile: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}grid_file'])!,
      thumbnailFile: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}thumbnail_file'])!,
    );
  }

  @override
  $ProjectsTable createAlias(String alias) {
    return $ProjectsTable(attachedDatabase, alias);
  }
}

class Project extends DataClass implements Insertable<Project> {
  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String paletteId;
  final int boardPegs;
  final int cols;
  final int rows;
  final String paramsJson;
  final String compositionJson;
  final bool hasManualEdits;
  final String progressJson;
  final String sourceFile;
  final String? maskFile;
  final String gridFile;
  final String thumbnailFile;
  const Project(
      {required this.id,
      required this.name,
      required this.createdAt,
      required this.updatedAt,
      required this.paletteId,
      required this.boardPegs,
      required this.cols,
      required this.rows,
      required this.paramsJson,
      required this.compositionJson,
      required this.hasManualEdits,
      required this.progressJson,
      required this.sourceFile,
      this.maskFile,
      required this.gridFile,
      required this.thumbnailFile});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['palette_id'] = Variable<String>(paletteId);
    map['board_pegs'] = Variable<int>(boardPegs);
    map['cols'] = Variable<int>(cols);
    map['rows'] = Variable<int>(rows);
    map['params_json'] = Variable<String>(paramsJson);
    map['composition_json'] = Variable<String>(compositionJson);
    map['has_manual_edits'] = Variable<bool>(hasManualEdits);
    map['progress_json'] = Variable<String>(progressJson);
    map['source_file'] = Variable<String>(sourceFile);
    if (!nullToAbsent || maskFile != null) {
      map['mask_file'] = Variable<String>(maskFile);
    }
    map['grid_file'] = Variable<String>(gridFile);
    map['thumbnail_file'] = Variable<String>(thumbnailFile);
    return map;
  }

  ProjectsCompanion toCompanion(bool nullToAbsent) {
    return ProjectsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      paletteId: Value(paletteId),
      boardPegs: Value(boardPegs),
      cols: Value(cols),
      rows: Value(rows),
      paramsJson: Value(paramsJson),
      compositionJson: Value(compositionJson),
      hasManualEdits: Value(hasManualEdits),
      progressJson: Value(progressJson),
      sourceFile: Value(sourceFile),
      maskFile: maskFile == null && nullToAbsent
          ? const Value.absent()
          : Value(maskFile),
      gridFile: Value(gridFile),
      thumbnailFile: Value(thumbnailFile),
    );
  }

  factory Project.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Project(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      paletteId: serializer.fromJson<String>(json['paletteId']),
      boardPegs: serializer.fromJson<int>(json['boardPegs']),
      cols: serializer.fromJson<int>(json['cols']),
      rows: serializer.fromJson<int>(json['rows']),
      paramsJson: serializer.fromJson<String>(json['paramsJson']),
      compositionJson: serializer.fromJson<String>(json['compositionJson']),
      hasManualEdits: serializer.fromJson<bool>(json['hasManualEdits']),
      progressJson: serializer.fromJson<String>(json['progressJson']),
      sourceFile: serializer.fromJson<String>(json['sourceFile']),
      maskFile: serializer.fromJson<String?>(json['maskFile']),
      gridFile: serializer.fromJson<String>(json['gridFile']),
      thumbnailFile: serializer.fromJson<String>(json['thumbnailFile']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'paletteId': serializer.toJson<String>(paletteId),
      'boardPegs': serializer.toJson<int>(boardPegs),
      'cols': serializer.toJson<int>(cols),
      'rows': serializer.toJson<int>(rows),
      'paramsJson': serializer.toJson<String>(paramsJson),
      'compositionJson': serializer.toJson<String>(compositionJson),
      'hasManualEdits': serializer.toJson<bool>(hasManualEdits),
      'progressJson': serializer.toJson<String>(progressJson),
      'sourceFile': serializer.toJson<String>(sourceFile),
      'maskFile': serializer.toJson<String?>(maskFile),
      'gridFile': serializer.toJson<String>(gridFile),
      'thumbnailFile': serializer.toJson<String>(thumbnailFile),
    };
  }

  Project copyWith(
          {int? id,
          String? name,
          DateTime? createdAt,
          DateTime? updatedAt,
          String? paletteId,
          int? boardPegs,
          int? cols,
          int? rows,
          String? paramsJson,
          String? compositionJson,
          bool? hasManualEdits,
          String? progressJson,
          String? sourceFile,
          Value<String?> maskFile = const Value.absent(),
          String? gridFile,
          String? thumbnailFile}) =>
      Project(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        paletteId: paletteId ?? this.paletteId,
        boardPegs: boardPegs ?? this.boardPegs,
        cols: cols ?? this.cols,
        rows: rows ?? this.rows,
        paramsJson: paramsJson ?? this.paramsJson,
        compositionJson: compositionJson ?? this.compositionJson,
        hasManualEdits: hasManualEdits ?? this.hasManualEdits,
        progressJson: progressJson ?? this.progressJson,
        sourceFile: sourceFile ?? this.sourceFile,
        maskFile: maskFile.present ? maskFile.value : this.maskFile,
        gridFile: gridFile ?? this.gridFile,
        thumbnailFile: thumbnailFile ?? this.thumbnailFile,
      );
  Project copyWithCompanion(ProjectsCompanion data) {
    return Project(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      paletteId: data.paletteId.present ? data.paletteId.value : this.paletteId,
      boardPegs: data.boardPegs.present ? data.boardPegs.value : this.boardPegs,
      cols: data.cols.present ? data.cols.value : this.cols,
      rows: data.rows.present ? data.rows.value : this.rows,
      paramsJson:
          data.paramsJson.present ? data.paramsJson.value : this.paramsJson,
      compositionJson: data.compositionJson.present
          ? data.compositionJson.value
          : this.compositionJson,
      hasManualEdits: data.hasManualEdits.present
          ? data.hasManualEdits.value
          : this.hasManualEdits,
      progressJson: data.progressJson.present
          ? data.progressJson.value
          : this.progressJson,
      sourceFile:
          data.sourceFile.present ? data.sourceFile.value : this.sourceFile,
      maskFile: data.maskFile.present ? data.maskFile.value : this.maskFile,
      gridFile: data.gridFile.present ? data.gridFile.value : this.gridFile,
      thumbnailFile: data.thumbnailFile.present
          ? data.thumbnailFile.value
          : this.thumbnailFile,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Project(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('paletteId: $paletteId, ')
          ..write('boardPegs: $boardPegs, ')
          ..write('cols: $cols, ')
          ..write('rows: $rows, ')
          ..write('paramsJson: $paramsJson, ')
          ..write('compositionJson: $compositionJson, ')
          ..write('hasManualEdits: $hasManualEdits, ')
          ..write('progressJson: $progressJson, ')
          ..write('sourceFile: $sourceFile, ')
          ..write('maskFile: $maskFile, ')
          ..write('gridFile: $gridFile, ')
          ..write('thumbnailFile: $thumbnailFile')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      name,
      createdAt,
      updatedAt,
      paletteId,
      boardPegs,
      cols,
      rows,
      paramsJson,
      compositionJson,
      hasManualEdits,
      progressJson,
      sourceFile,
      maskFile,
      gridFile,
      thumbnailFile);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Project &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.paletteId == this.paletteId &&
          other.boardPegs == this.boardPegs &&
          other.cols == this.cols &&
          other.rows == this.rows &&
          other.paramsJson == this.paramsJson &&
          other.compositionJson == this.compositionJson &&
          other.hasManualEdits == this.hasManualEdits &&
          other.progressJson == this.progressJson &&
          other.sourceFile == this.sourceFile &&
          other.maskFile == this.maskFile &&
          other.gridFile == this.gridFile &&
          other.thumbnailFile == this.thumbnailFile);
}

class ProjectsCompanion extends UpdateCompanion<Project> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String> paletteId;
  final Value<int> boardPegs;
  final Value<int> cols;
  final Value<int> rows;
  final Value<String> paramsJson;
  final Value<String> compositionJson;
  final Value<bool> hasManualEdits;
  final Value<String> progressJson;
  final Value<String> sourceFile;
  final Value<String?> maskFile;
  final Value<String> gridFile;
  final Value<String> thumbnailFile;
  const ProjectsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.paletteId = const Value.absent(),
    this.boardPegs = const Value.absent(),
    this.cols = const Value.absent(),
    this.rows = const Value.absent(),
    this.paramsJson = const Value.absent(),
    this.compositionJson = const Value.absent(),
    this.hasManualEdits = const Value.absent(),
    this.progressJson = const Value.absent(),
    this.sourceFile = const Value.absent(),
    this.maskFile = const Value.absent(),
    this.gridFile = const Value.absent(),
    this.thumbnailFile = const Value.absent(),
  });
  ProjectsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required DateTime createdAt,
    required DateTime updatedAt,
    required String paletteId,
    required int boardPegs,
    required int cols,
    required int rows,
    required String paramsJson,
    required String compositionJson,
    this.hasManualEdits = const Value.absent(),
    this.progressJson = const Value.absent(),
    required String sourceFile,
    this.maskFile = const Value.absent(),
    required String gridFile,
    required String thumbnailFile,
  })  : name = Value(name),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt),
        paletteId = Value(paletteId),
        boardPegs = Value(boardPegs),
        cols = Value(cols),
        rows = Value(rows),
        paramsJson = Value(paramsJson),
        compositionJson = Value(compositionJson),
        sourceFile = Value(sourceFile),
        gridFile = Value(gridFile),
        thumbnailFile = Value(thumbnailFile);
  static Insertable<Project> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? paletteId,
    Expression<int>? boardPegs,
    Expression<int>? cols,
    Expression<int>? rows,
    Expression<String>? paramsJson,
    Expression<String>? compositionJson,
    Expression<bool>? hasManualEdits,
    Expression<String>? progressJson,
    Expression<String>? sourceFile,
    Expression<String>? maskFile,
    Expression<String>? gridFile,
    Expression<String>? thumbnailFile,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (paletteId != null) 'palette_id': paletteId,
      if (boardPegs != null) 'board_pegs': boardPegs,
      if (cols != null) 'cols': cols,
      if (rows != null) 'rows': rows,
      if (paramsJson != null) 'params_json': paramsJson,
      if (compositionJson != null) 'composition_json': compositionJson,
      if (hasManualEdits != null) 'has_manual_edits': hasManualEdits,
      if (progressJson != null) 'progress_json': progressJson,
      if (sourceFile != null) 'source_file': sourceFile,
      if (maskFile != null) 'mask_file': maskFile,
      if (gridFile != null) 'grid_file': gridFile,
      if (thumbnailFile != null) 'thumbnail_file': thumbnailFile,
    });
  }

  ProjectsCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<String>? paletteId,
      Value<int>? boardPegs,
      Value<int>? cols,
      Value<int>? rows,
      Value<String>? paramsJson,
      Value<String>? compositionJson,
      Value<bool>? hasManualEdits,
      Value<String>? progressJson,
      Value<String>? sourceFile,
      Value<String?>? maskFile,
      Value<String>? gridFile,
      Value<String>? thumbnailFile}) {
    return ProjectsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      paletteId: paletteId ?? this.paletteId,
      boardPegs: boardPegs ?? this.boardPegs,
      cols: cols ?? this.cols,
      rows: rows ?? this.rows,
      paramsJson: paramsJson ?? this.paramsJson,
      compositionJson: compositionJson ?? this.compositionJson,
      hasManualEdits: hasManualEdits ?? this.hasManualEdits,
      progressJson: progressJson ?? this.progressJson,
      sourceFile: sourceFile ?? this.sourceFile,
      maskFile: maskFile ?? this.maskFile,
      gridFile: gridFile ?? this.gridFile,
      thumbnailFile: thumbnailFile ?? this.thumbnailFile,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (paletteId.present) {
      map['palette_id'] = Variable<String>(paletteId.value);
    }
    if (boardPegs.present) {
      map['board_pegs'] = Variable<int>(boardPegs.value);
    }
    if (cols.present) {
      map['cols'] = Variable<int>(cols.value);
    }
    if (rows.present) {
      map['rows'] = Variable<int>(rows.value);
    }
    if (paramsJson.present) {
      map['params_json'] = Variable<String>(paramsJson.value);
    }
    if (compositionJson.present) {
      map['composition_json'] = Variable<String>(compositionJson.value);
    }
    if (hasManualEdits.present) {
      map['has_manual_edits'] = Variable<bool>(hasManualEdits.value);
    }
    if (progressJson.present) {
      map['progress_json'] = Variable<String>(progressJson.value);
    }
    if (sourceFile.present) {
      map['source_file'] = Variable<String>(sourceFile.value);
    }
    if (maskFile.present) {
      map['mask_file'] = Variable<String>(maskFile.value);
    }
    if (gridFile.present) {
      map['grid_file'] = Variable<String>(gridFile.value);
    }
    if (thumbnailFile.present) {
      map['thumbnail_file'] = Variable<String>(thumbnailFile.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProjectsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('paletteId: $paletteId, ')
          ..write('boardPegs: $boardPegs, ')
          ..write('cols: $cols, ')
          ..write('rows: $rows, ')
          ..write('paramsJson: $paramsJson, ')
          ..write('compositionJson: $compositionJson, ')
          ..write('hasManualEdits: $hasManualEdits, ')
          ..write('progressJson: $progressJson, ')
          ..write('sourceFile: $sourceFile, ')
          ..write('maskFile: $maskFile, ')
          ..write('gridFile: $gridFile, ')
          ..write('thumbnailFile: $thumbnailFile')
          ..write(')'))
        .toString();
  }
}

class $InventoryItemsTable extends InventoryItems
    with TableInfo<$InventoryItemsTable, InventoryItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _paletteIdMeta =
      const VerificationMeta('paletteId');
  @override
  late final GeneratedColumn<String> paletteId = GeneratedColumn<String>(
      'palette_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
      'code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _ownedMeta = const VerificationMeta('owned');
  @override
  late final GeneratedColumn<bool> owned = GeneratedColumn<bool>(
      'owned', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("owned" IN (0, 1))'));
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
      'count', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [paletteId, code, owned, count];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_items';
  @override
  VerificationContext validateIntegrity(Insertable<InventoryItem> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('palette_id')) {
      context.handle(_paletteIdMeta,
          paletteId.isAcceptableOrUnknown(data['palette_id']!, _paletteIdMeta));
    } else if (isInserting) {
      context.missing(_paletteIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
          _codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('owned')) {
      context.handle(
          _ownedMeta, owned.isAcceptableOrUnknown(data['owned']!, _ownedMeta));
    } else if (isInserting) {
      context.missing(_ownedMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
          _countMeta, count.isAcceptableOrUnknown(data['count']!, _countMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {paletteId, code};
  @override
  InventoryItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryItem(
      paletteId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}palette_id'])!,
      code: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}code'])!,
      owned: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}owned'])!,
      count: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}count']),
    );
  }

  @override
  $InventoryItemsTable createAlias(String alias) {
    return $InventoryItemsTable(attachedDatabase, alias);
  }
}

class InventoryItem extends DataClass implements Insertable<InventoryItem> {
  final String paletteId;
  final String code;
  final bool owned;

  /// null = owned without counting.
  final int? count;
  const InventoryItem(
      {required this.paletteId,
      required this.code,
      required this.owned,
      this.count});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['palette_id'] = Variable<String>(paletteId);
    map['code'] = Variable<String>(code);
    map['owned'] = Variable<bool>(owned);
    if (!nullToAbsent || count != null) {
      map['count'] = Variable<int>(count);
    }
    return map;
  }

  InventoryItemsCompanion toCompanion(bool nullToAbsent) {
    return InventoryItemsCompanion(
      paletteId: Value(paletteId),
      code: Value(code),
      owned: Value(owned),
      count:
          count == null && nullToAbsent ? const Value.absent() : Value(count),
    );
  }

  factory InventoryItem.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryItem(
      paletteId: serializer.fromJson<String>(json['paletteId']),
      code: serializer.fromJson<String>(json['code']),
      owned: serializer.fromJson<bool>(json['owned']),
      count: serializer.fromJson<int?>(json['count']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'paletteId': serializer.toJson<String>(paletteId),
      'code': serializer.toJson<String>(code),
      'owned': serializer.toJson<bool>(owned),
      'count': serializer.toJson<int?>(count),
    };
  }

  InventoryItem copyWith(
          {String? paletteId,
          String? code,
          bool? owned,
          Value<int?> count = const Value.absent()}) =>
      InventoryItem(
        paletteId: paletteId ?? this.paletteId,
        code: code ?? this.code,
        owned: owned ?? this.owned,
        count: count.present ? count.value : this.count,
      );
  InventoryItem copyWithCompanion(InventoryItemsCompanion data) {
    return InventoryItem(
      paletteId: data.paletteId.present ? data.paletteId.value : this.paletteId,
      code: data.code.present ? data.code.value : this.code,
      owned: data.owned.present ? data.owned.value : this.owned,
      count: data.count.present ? data.count.value : this.count,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryItem(')
          ..write('paletteId: $paletteId, ')
          ..write('code: $code, ')
          ..write('owned: $owned, ')
          ..write('count: $count')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(paletteId, code, owned, count);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryItem &&
          other.paletteId == this.paletteId &&
          other.code == this.code &&
          other.owned == this.owned &&
          other.count == this.count);
}

class InventoryItemsCompanion extends UpdateCompanion<InventoryItem> {
  final Value<String> paletteId;
  final Value<String> code;
  final Value<bool> owned;
  final Value<int?> count;
  final Value<int> rowid;
  const InventoryItemsCompanion({
    this.paletteId = const Value.absent(),
    this.code = const Value.absent(),
    this.owned = const Value.absent(),
    this.count = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryItemsCompanion.insert({
    required String paletteId,
    required String code,
    required bool owned,
    this.count = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : paletteId = Value(paletteId),
        code = Value(code),
        owned = Value(owned);
  static Insertable<InventoryItem> custom({
    Expression<String>? paletteId,
    Expression<String>? code,
    Expression<bool>? owned,
    Expression<int>? count,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (paletteId != null) 'palette_id': paletteId,
      if (code != null) 'code': code,
      if (owned != null) 'owned': owned,
      if (count != null) 'count': count,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryItemsCompanion copyWith(
      {Value<String>? paletteId,
      Value<String>? code,
      Value<bool>? owned,
      Value<int?>? count,
      Value<int>? rowid}) {
    return InventoryItemsCompanion(
      paletteId: paletteId ?? this.paletteId,
      code: code ?? this.code,
      owned: owned ?? this.owned,
      count: count ?? this.count,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (paletteId.present) {
      map['palette_id'] = Variable<String>(paletteId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (owned.present) {
      map['owned'] = Variable<bool>(owned.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryItemsCompanion(')
          ..write('paletteId: $paletteId, ')
          ..write('code: $code, ')
          ..write('owned: $owned, ')
          ..write('count: $count, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ColorOverridesTable extends ColorOverrides
    with TableInfo<$ColorOverridesTable, ColorOverride> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ColorOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _paletteIdMeta =
      const VerificationMeta('paletteId');
  @override
  late final GeneratedColumn<String> paletteId = GeneratedColumn<String>(
      'palette_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
      'code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _hexMeta = const VerificationMeta('hex');
  @override
  late final GeneratedColumn<String> hex = GeneratedColumn<String>(
      'hex', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [paletteId, code, hex];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'color_overrides';
  @override
  VerificationContext validateIntegrity(Insertable<ColorOverride> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('palette_id')) {
      context.handle(_paletteIdMeta,
          paletteId.isAcceptableOrUnknown(data['palette_id']!, _paletteIdMeta));
    } else if (isInserting) {
      context.missing(_paletteIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
          _codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('hex')) {
      context.handle(
          _hexMeta, hex.isAcceptableOrUnknown(data['hex']!, _hexMeta));
    } else if (isInserting) {
      context.missing(_hexMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {paletteId, code};
  @override
  ColorOverride map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ColorOverride(
      paletteId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}palette_id'])!,
      code: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}code'])!,
      hex: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hex'])!,
    );
  }

  @override
  $ColorOverridesTable createAlias(String alias) {
    return $ColorOverridesTable(attachedDatabase, alias);
  }
}

class ColorOverride extends DataClass implements Insertable<ColorOverride> {
  final String paletteId;
  final String code;
  final String hex;
  const ColorOverride(
      {required this.paletteId, required this.code, required this.hex});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['palette_id'] = Variable<String>(paletteId);
    map['code'] = Variable<String>(code);
    map['hex'] = Variable<String>(hex);
    return map;
  }

  ColorOverridesCompanion toCompanion(bool nullToAbsent) {
    return ColorOverridesCompanion(
      paletteId: Value(paletteId),
      code: Value(code),
      hex: Value(hex),
    );
  }

  factory ColorOverride.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ColorOverride(
      paletteId: serializer.fromJson<String>(json['paletteId']),
      code: serializer.fromJson<String>(json['code']),
      hex: serializer.fromJson<String>(json['hex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'paletteId': serializer.toJson<String>(paletteId),
      'code': serializer.toJson<String>(code),
      'hex': serializer.toJson<String>(hex),
    };
  }

  ColorOverride copyWith({String? paletteId, String? code, String? hex}) =>
      ColorOverride(
        paletteId: paletteId ?? this.paletteId,
        code: code ?? this.code,
        hex: hex ?? this.hex,
      );
  ColorOverride copyWithCompanion(ColorOverridesCompanion data) {
    return ColorOverride(
      paletteId: data.paletteId.present ? data.paletteId.value : this.paletteId,
      code: data.code.present ? data.code.value : this.code,
      hex: data.hex.present ? data.hex.value : this.hex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ColorOverride(')
          ..write('paletteId: $paletteId, ')
          ..write('code: $code, ')
          ..write('hex: $hex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(paletteId, code, hex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ColorOverride &&
          other.paletteId == this.paletteId &&
          other.code == this.code &&
          other.hex == this.hex);
}

class ColorOverridesCompanion extends UpdateCompanion<ColorOverride> {
  final Value<String> paletteId;
  final Value<String> code;
  final Value<String> hex;
  final Value<int> rowid;
  const ColorOverridesCompanion({
    this.paletteId = const Value.absent(),
    this.code = const Value.absent(),
    this.hex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ColorOverridesCompanion.insert({
    required String paletteId,
    required String code,
    required String hex,
    this.rowid = const Value.absent(),
  })  : paletteId = Value(paletteId),
        code = Value(code),
        hex = Value(hex);
  static Insertable<ColorOverride> custom({
    Expression<String>? paletteId,
    Expression<String>? code,
    Expression<String>? hex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (paletteId != null) 'palette_id': paletteId,
      if (code != null) 'code': code,
      if (hex != null) 'hex': hex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ColorOverridesCompanion copyWith(
      {Value<String>? paletteId,
      Value<String>? code,
      Value<String>? hex,
      Value<int>? rowid}) {
    return ColorOverridesCompanion(
      paletteId: paletteId ?? this.paletteId,
      code: code ?? this.code,
      hex: hex ?? this.hex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (paletteId.present) {
      map['palette_id'] = Variable<String>(paletteId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (hex.present) {
      map['hex'] = Variable<String>(hex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ColorOverridesCompanion(')
          ..write('paletteId: $paletteId, ')
          ..write('code: $code, ')
          ..write('hex: $hex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsEntriesTable extends SettingsEntries
    with TableInfo<$SettingsEntriesTable, SettingsEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings_entries';
  @override
  VerificationContext validateIntegrity(Insertable<SettingsEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingsEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsEntry(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SettingsEntriesTable createAlias(String alias) {
    return $SettingsEntriesTable(attachedDatabase, alias);
  }
}

class SettingsEntry extends DataClass implements Insertable<SettingsEntry> {
  final String key;
  final String value;
  const SettingsEntry({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsEntriesCompanion toCompanion(bool nullToAbsent) {
    return SettingsEntriesCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory SettingsEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsEntry(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingsEntry copyWith({String? key, String? value}) => SettingsEntry(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SettingsEntry copyWithCompanion(SettingsEntriesCompanion data) {
    return SettingsEntry(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsEntry(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsEntry &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsEntriesCompanion extends UpdateCompanion<SettingsEntry> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsEntriesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsEntriesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<SettingsEntry> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsEntriesCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SettingsEntriesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsEntriesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProjectsTable projects = $ProjectsTable(this);
  late final $InventoryItemsTable inventoryItems = $InventoryItemsTable(this);
  late final $ColorOverridesTable colorOverrides = $ColorOverridesTable(this);
  late final $SettingsEntriesTable settingsEntries =
      $SettingsEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [projects, inventoryItems, colorOverrides, settingsEntries];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$ProjectsTableCreateCompanionBuilder = ProjectsCompanion Function({
  Value<int> id,
  required String name,
  required DateTime createdAt,
  required DateTime updatedAt,
  required String paletteId,
  required int boardPegs,
  required int cols,
  required int rows,
  required String paramsJson,
  required String compositionJson,
  Value<bool> hasManualEdits,
  Value<String> progressJson,
  required String sourceFile,
  Value<String?> maskFile,
  required String gridFile,
  required String thumbnailFile,
});
typedef $$ProjectsTableUpdateCompanionBuilder = ProjectsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<String> paletteId,
  Value<int> boardPegs,
  Value<int> cols,
  Value<int> rows,
  Value<String> paramsJson,
  Value<String> compositionJson,
  Value<bool> hasManualEdits,
  Value<String> progressJson,
  Value<String> sourceFile,
  Value<String?> maskFile,
  Value<String> gridFile,
  Value<String> thumbnailFile,
});

class $$ProjectsTableFilterComposer
    extends Composer<_$AppDatabase, $ProjectsTable> {
  $$ProjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paletteId => $composableBuilder(
      column: $table.paletteId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get boardPegs => $composableBuilder(
      column: $table.boardPegs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cols => $composableBuilder(
      column: $table.cols, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rows => $composableBuilder(
      column: $table.rows, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paramsJson => $composableBuilder(
      column: $table.paramsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get compositionJson => $composableBuilder(
      column: $table.compositionJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get hasManualEdits => $composableBuilder(
      column: $table.hasManualEdits,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get progressJson => $composableBuilder(
      column: $table.progressJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourceFile => $composableBuilder(
      column: $table.sourceFile, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get maskFile => $composableBuilder(
      column: $table.maskFile, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gridFile => $composableBuilder(
      column: $table.gridFile, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get thumbnailFile => $composableBuilder(
      column: $table.thumbnailFile, builder: (column) => ColumnFilters(column));
}

class $$ProjectsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProjectsTable> {
  $$ProjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paletteId => $composableBuilder(
      column: $table.paletteId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get boardPegs => $composableBuilder(
      column: $table.boardPegs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cols => $composableBuilder(
      column: $table.cols, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rows => $composableBuilder(
      column: $table.rows, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paramsJson => $composableBuilder(
      column: $table.paramsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get compositionJson => $composableBuilder(
      column: $table.compositionJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get hasManualEdits => $composableBuilder(
      column: $table.hasManualEdits,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get progressJson => $composableBuilder(
      column: $table.progressJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourceFile => $composableBuilder(
      column: $table.sourceFile, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get maskFile => $composableBuilder(
      column: $table.maskFile, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gridFile => $composableBuilder(
      column: $table.gridFile, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get thumbnailFile => $composableBuilder(
      column: $table.thumbnailFile,
      builder: (column) => ColumnOrderings(column));
}

class $$ProjectsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProjectsTable> {
  $$ProjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get paletteId =>
      $composableBuilder(column: $table.paletteId, builder: (column) => column);

  GeneratedColumn<int> get boardPegs =>
      $composableBuilder(column: $table.boardPegs, builder: (column) => column);

  GeneratedColumn<int> get cols =>
      $composableBuilder(column: $table.cols, builder: (column) => column);

  GeneratedColumn<int> get rows =>
      $composableBuilder(column: $table.rows, builder: (column) => column);

  GeneratedColumn<String> get paramsJson => $composableBuilder(
      column: $table.paramsJson, builder: (column) => column);

  GeneratedColumn<String> get compositionJson => $composableBuilder(
      column: $table.compositionJson, builder: (column) => column);

  GeneratedColumn<bool> get hasManualEdits => $composableBuilder(
      column: $table.hasManualEdits, builder: (column) => column);

  GeneratedColumn<String> get progressJson => $composableBuilder(
      column: $table.progressJson, builder: (column) => column);

  GeneratedColumn<String> get sourceFile => $composableBuilder(
      column: $table.sourceFile, builder: (column) => column);

  GeneratedColumn<String> get maskFile =>
      $composableBuilder(column: $table.maskFile, builder: (column) => column);

  GeneratedColumn<String> get gridFile =>
      $composableBuilder(column: $table.gridFile, builder: (column) => column);

  GeneratedColumn<String> get thumbnailFile => $composableBuilder(
      column: $table.thumbnailFile, builder: (column) => column);
}

class $$ProjectsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ProjectsTable,
    Project,
    $$ProjectsTableFilterComposer,
    $$ProjectsTableOrderingComposer,
    $$ProjectsTableAnnotationComposer,
    $$ProjectsTableCreateCompanionBuilder,
    $$ProjectsTableUpdateCompanionBuilder,
    (Project, BaseReferences<_$AppDatabase, $ProjectsTable, Project>),
    Project,
    PrefetchHooks Function()> {
  $$ProjectsTableTableManager(_$AppDatabase db, $ProjectsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<String> paletteId = const Value.absent(),
            Value<int> boardPegs = const Value.absent(),
            Value<int> cols = const Value.absent(),
            Value<int> rows = const Value.absent(),
            Value<String> paramsJson = const Value.absent(),
            Value<String> compositionJson = const Value.absent(),
            Value<bool> hasManualEdits = const Value.absent(),
            Value<String> progressJson = const Value.absent(),
            Value<String> sourceFile = const Value.absent(),
            Value<String?> maskFile = const Value.absent(),
            Value<String> gridFile = const Value.absent(),
            Value<String> thumbnailFile = const Value.absent(),
          }) =>
              ProjectsCompanion(
            id: id,
            name: name,
            createdAt: createdAt,
            updatedAt: updatedAt,
            paletteId: paletteId,
            boardPegs: boardPegs,
            cols: cols,
            rows: rows,
            paramsJson: paramsJson,
            compositionJson: compositionJson,
            hasManualEdits: hasManualEdits,
            progressJson: progressJson,
            sourceFile: sourceFile,
            maskFile: maskFile,
            gridFile: gridFile,
            thumbnailFile: thumbnailFile,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            required DateTime createdAt,
            required DateTime updatedAt,
            required String paletteId,
            required int boardPegs,
            required int cols,
            required int rows,
            required String paramsJson,
            required String compositionJson,
            Value<bool> hasManualEdits = const Value.absent(),
            Value<String> progressJson = const Value.absent(),
            required String sourceFile,
            Value<String?> maskFile = const Value.absent(),
            required String gridFile,
            required String thumbnailFile,
          }) =>
              ProjectsCompanion.insert(
            id: id,
            name: name,
            createdAt: createdAt,
            updatedAt: updatedAt,
            paletteId: paletteId,
            boardPegs: boardPegs,
            cols: cols,
            rows: rows,
            paramsJson: paramsJson,
            compositionJson: compositionJson,
            hasManualEdits: hasManualEdits,
            progressJson: progressJson,
            sourceFile: sourceFile,
            maskFile: maskFile,
            gridFile: gridFile,
            thumbnailFile: thumbnailFile,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ProjectsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ProjectsTable,
    Project,
    $$ProjectsTableFilterComposer,
    $$ProjectsTableOrderingComposer,
    $$ProjectsTableAnnotationComposer,
    $$ProjectsTableCreateCompanionBuilder,
    $$ProjectsTableUpdateCompanionBuilder,
    (Project, BaseReferences<_$AppDatabase, $ProjectsTable, Project>),
    Project,
    PrefetchHooks Function()>;
typedef $$InventoryItemsTableCreateCompanionBuilder = InventoryItemsCompanion
    Function({
  required String paletteId,
  required String code,
  required bool owned,
  Value<int?> count,
  Value<int> rowid,
});
typedef $$InventoryItemsTableUpdateCompanionBuilder = InventoryItemsCompanion
    Function({
  Value<String> paletteId,
  Value<String> code,
  Value<bool> owned,
  Value<int?> count,
  Value<int> rowid,
});

class $$InventoryItemsTableFilterComposer
    extends Composer<_$AppDatabase, $InventoryItemsTable> {
  $$InventoryItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get paletteId => $composableBuilder(
      column: $table.paletteId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get owned => $composableBuilder(
      column: $table.owned, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get count => $composableBuilder(
      column: $table.count, builder: (column) => ColumnFilters(column));
}

class $$InventoryItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $InventoryItemsTable> {
  $$InventoryItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get paletteId => $composableBuilder(
      column: $table.paletteId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get owned => $composableBuilder(
      column: $table.owned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get count => $composableBuilder(
      column: $table.count, builder: (column) => ColumnOrderings(column));
}

class $$InventoryItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventoryItemsTable> {
  $$InventoryItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get paletteId =>
      $composableBuilder(column: $table.paletteId, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<bool> get owned =>
      $composableBuilder(column: $table.owned, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);
}

class $$InventoryItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $InventoryItemsTable,
    InventoryItem,
    $$InventoryItemsTableFilterComposer,
    $$InventoryItemsTableOrderingComposer,
    $$InventoryItemsTableAnnotationComposer,
    $$InventoryItemsTableCreateCompanionBuilder,
    $$InventoryItemsTableUpdateCompanionBuilder,
    (
      InventoryItem,
      BaseReferences<_$AppDatabase, $InventoryItemsTable, InventoryItem>
    ),
    InventoryItem,
    PrefetchHooks Function()> {
  $$InventoryItemsTableTableManager(
      _$AppDatabase db, $InventoryItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InventoryItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InventoryItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> paletteId = const Value.absent(),
            Value<String> code = const Value.absent(),
            Value<bool> owned = const Value.absent(),
            Value<int?> count = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              InventoryItemsCompanion(
            paletteId: paletteId,
            code: code,
            owned: owned,
            count: count,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String paletteId,
            required String code,
            required bool owned,
            Value<int?> count = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              InventoryItemsCompanion.insert(
            paletteId: paletteId,
            code: code,
            owned: owned,
            count: count,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$InventoryItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $InventoryItemsTable,
    InventoryItem,
    $$InventoryItemsTableFilterComposer,
    $$InventoryItemsTableOrderingComposer,
    $$InventoryItemsTableAnnotationComposer,
    $$InventoryItemsTableCreateCompanionBuilder,
    $$InventoryItemsTableUpdateCompanionBuilder,
    (
      InventoryItem,
      BaseReferences<_$AppDatabase, $InventoryItemsTable, InventoryItem>
    ),
    InventoryItem,
    PrefetchHooks Function()>;
typedef $$ColorOverridesTableCreateCompanionBuilder = ColorOverridesCompanion
    Function({
  required String paletteId,
  required String code,
  required String hex,
  Value<int> rowid,
});
typedef $$ColorOverridesTableUpdateCompanionBuilder = ColorOverridesCompanion
    Function({
  Value<String> paletteId,
  Value<String> code,
  Value<String> hex,
  Value<int> rowid,
});

class $$ColorOverridesTableFilterComposer
    extends Composer<_$AppDatabase, $ColorOverridesTable> {
  $$ColorOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get paletteId => $composableBuilder(
      column: $table.paletteId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hex => $composableBuilder(
      column: $table.hex, builder: (column) => ColumnFilters(column));
}

class $$ColorOverridesTableOrderingComposer
    extends Composer<_$AppDatabase, $ColorOverridesTable> {
  $$ColorOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get paletteId => $composableBuilder(
      column: $table.paletteId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hex => $composableBuilder(
      column: $table.hex, builder: (column) => ColumnOrderings(column));
}

class $$ColorOverridesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ColorOverridesTable> {
  $$ColorOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get paletteId =>
      $composableBuilder(column: $table.paletteId, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get hex =>
      $composableBuilder(column: $table.hex, builder: (column) => column);
}

class $$ColorOverridesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ColorOverridesTable,
    ColorOverride,
    $$ColorOverridesTableFilterComposer,
    $$ColorOverridesTableOrderingComposer,
    $$ColorOverridesTableAnnotationComposer,
    $$ColorOverridesTableCreateCompanionBuilder,
    $$ColorOverridesTableUpdateCompanionBuilder,
    (
      ColorOverride,
      BaseReferences<_$AppDatabase, $ColorOverridesTable, ColorOverride>
    ),
    ColorOverride,
    PrefetchHooks Function()> {
  $$ColorOverridesTableTableManager(
      _$AppDatabase db, $ColorOverridesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ColorOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ColorOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ColorOverridesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> paletteId = const Value.absent(),
            Value<String> code = const Value.absent(),
            Value<String> hex = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ColorOverridesCompanion(
            paletteId: paletteId,
            code: code,
            hex: hex,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String paletteId,
            required String code,
            required String hex,
            Value<int> rowid = const Value.absent(),
          }) =>
              ColorOverridesCompanion.insert(
            paletteId: paletteId,
            code: code,
            hex: hex,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ColorOverridesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ColorOverridesTable,
    ColorOverride,
    $$ColorOverridesTableFilterComposer,
    $$ColorOverridesTableOrderingComposer,
    $$ColorOverridesTableAnnotationComposer,
    $$ColorOverridesTableCreateCompanionBuilder,
    $$ColorOverridesTableUpdateCompanionBuilder,
    (
      ColorOverride,
      BaseReferences<_$AppDatabase, $ColorOverridesTable, ColorOverride>
    ),
    ColorOverride,
    PrefetchHooks Function()>;
typedef $$SettingsEntriesTableCreateCompanionBuilder = SettingsEntriesCompanion
    Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsEntriesTableUpdateCompanionBuilder = SettingsEntriesCompanion
    Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SettingsEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SettingsEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsEntriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SettingsEntriesTable,
    SettingsEntry,
    $$SettingsEntriesTableFilterComposer,
    $$SettingsEntriesTableOrderingComposer,
    $$SettingsEntriesTableAnnotationComposer,
    $$SettingsEntriesTableCreateCompanionBuilder,
    $$SettingsEntriesTableUpdateCompanionBuilder,
    (
      SettingsEntry,
      BaseReferences<_$AppDatabase, $SettingsEntriesTable, SettingsEntry>
    ),
    SettingsEntry,
    PrefetchHooks Function()> {
  $$SettingsEntriesTableTableManager(
      _$AppDatabase db, $SettingsEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SettingsEntriesCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              SettingsEntriesCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SettingsEntriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SettingsEntriesTable,
    SettingsEntry,
    $$SettingsEntriesTableFilterComposer,
    $$SettingsEntriesTableOrderingComposer,
    $$SettingsEntriesTableAnnotationComposer,
    $$SettingsEntriesTableCreateCompanionBuilder,
    $$SettingsEntriesTableUpdateCompanionBuilder,
    (
      SettingsEntry,
      BaseReferences<_$AppDatabase, $SettingsEntriesTable, SettingsEntry>
    ),
    SettingsEntry,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProjectsTableTableManager get projects =>
      $$ProjectsTableTableManager(_db, _db.projects);
  $$InventoryItemsTableTableManager get inventoryItems =>
      $$InventoryItemsTableTableManager(_db, _db.inventoryItems);
  $$ColorOverridesTableTableManager get colorOverrides =>
      $$ColorOverridesTableTableManager(_db, _db.colorOverrides);
  $$SettingsEntriesTableTableManager get settingsEntries =>
      $$SettingsEntriesTableTableManager(_db, _db.settingsEntries);
}
