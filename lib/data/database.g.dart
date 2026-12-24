// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $FoldersTable extends Folders with TableInfo<$FoldersTable, FolderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoldersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES folders (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, parentId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'folders';
  @override
  VerificationContext validateIntegrity(
    Insertable<FolderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FolderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FolderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      ),
    );
  }

  @override
  $FoldersTable createAlias(String alias) {
    return $FoldersTable(attachedDatabase, alias);
  }
}

class FolderRow extends DataClass implements Insertable<FolderRow> {
  final int id;
  final String name;
  final int? parentId;
  const FolderRow({required this.id, required this.name, this.parentId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    return map;
  }

  FoldersCompanion toCompanion(bool nullToAbsent) {
    return FoldersCompanion(
      id: Value(id),
      name: Value(name),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
    );
  }

  factory FolderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FolderRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      parentId: serializer.fromJson<int?>(json['parentId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'parentId': serializer.toJson<int?>(parentId),
    };
  }

  FolderRow copyWith({
    int? id,
    String? name,
    Value<int?> parentId = const Value.absent(),
  }) => FolderRow(
    id: id ?? this.id,
    name: name ?? this.name,
    parentId: parentId.present ? parentId.value : this.parentId,
  );
  FolderRow copyWithCompanion(FoldersCompanion data) {
    return FolderRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FolderRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, parentId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FolderRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.parentId == this.parentId);
}

class FoldersCompanion extends UpdateCompanion<FolderRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int?> parentId;
  const FoldersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.parentId = const Value.absent(),
  });
  FoldersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.parentId = const Value.absent(),
  }) : name = Value(name);
  static Insertable<FolderRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? parentId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (parentId != null) 'parent_id': parentId,
    });
  }

  FoldersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int?>? parentId,
  }) {
    return FoldersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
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
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoldersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId')
          ..write(')'))
        .toString();
  }
}

class $SongsTable extends Songs with TableInfo<$SongsTable, SongRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SourceKind, String> sourceKind =
      GeneratedColumn<String>(
        'source_kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SourceKind>($SongsTable.$convertersourceKind);
  static const VerificationMeta _uriOrVideoIdMeta = const VerificationMeta(
    'uriOrVideoId',
  );
  @override
  late final GeneratedColumn<String> uriOrVideoId = GeneratedColumn<String>(
    'uri_or_video_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMsMeta = const VerificationMeta(
    'addedAtMs',
  );
  @override
  late final GeneratedColumn<int> addedAtMs = GeneratedColumn<int>(
    'added_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastOpenedAtMsMeta = const VerificationMeta(
    'lastOpenedAtMs',
  );
  @override
  late final GeneratedColumn<int> lastOpenedAtMs = GeneratedColumn<int>(
    'last_opened_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _folderIdMeta = const VerificationMeta(
    'folderId',
  );
  @override
  late final GeneratedColumn<int> folderId = GeneratedColumn<int>(
    'folder_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES folders (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChordVersion?, String>
  writtenVersion = GeneratedColumn<String>(
    'written_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<ChordVersion?>($SongsTable.$converterwrittenVersionn);
  @override
  late final GeneratedColumnWithTypeConverter<ChordVersion?, String>
  shownVersion = GeneratedColumn<String>(
    'shown_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<ChordVersion?>($SongsTable.$convertershownVersionn);
  static const VerificationMeta _transposeSemitonesMeta =
      const VerificationMeta('transposeSemitones');
  @override
  late final GeneratedColumn<int> transposeSemitones = GeneratedColumn<int>(
    'transpose_semitones',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    sourceKind,
    uriOrVideoId,
    addedAtMs,
    lastOpenedAtMs,
    artist,
    note,
    folderId,
    writtenVersion,
    shownVersion,
    transposeSemitones,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'songs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('uri_or_video_id')) {
      context.handle(
        _uriOrVideoIdMeta,
        uriOrVideoId.isAcceptableOrUnknown(
          data['uri_or_video_id']!,
          _uriOrVideoIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_uriOrVideoIdMeta);
    }
    if (data.containsKey('added_at_ms')) {
      context.handle(
        _addedAtMsMeta,
        addedAtMs.isAcceptableOrUnknown(data['added_at_ms']!, _addedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMsMeta);
    }
    if (data.containsKey('last_opened_at_ms')) {
      context.handle(
        _lastOpenedAtMsMeta,
        lastOpenedAtMs.isAcceptableOrUnknown(
          data['last_opened_at_ms']!,
          _lastOpenedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    if (data.containsKey('transpose_semitones')) {
      context.handle(
        _transposeSemitonesMeta,
        transposeSemitones.isAcceptableOrUnknown(
          data['transpose_semitones']!,
          _transposeSemitonesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SongRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      sourceKind: $SongsTable.$convertersourceKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source_kind'],
        )!,
      ),
      uriOrVideoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri_or_video_id'],
      )!,
      addedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at_ms'],
      )!,
      lastOpenedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_opened_at_ms'],
      ),
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}folder_id'],
      ),
      writtenVersion: $SongsTable.$converterwrittenVersionn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}written_version'],
        ),
      ),
      shownVersion: $SongsTable.$convertershownVersionn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}shown_version'],
        ),
      ),
      transposeSemitones: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transpose_semitones'],
      ),
    );
  }

  @override
  $SongsTable createAlias(String alias) {
    return $SongsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SourceKind, String, String> $convertersourceKind =
      const EnumNameConverter<SourceKind>(SourceKind.values);
  static JsonTypeConverter2<ChordVersion, String, String>
  $converterwrittenVersion = const EnumNameConverter<ChordVersion>(
    ChordVersion.values,
  );
  static JsonTypeConverter2<ChordVersion?, String?, String?>
  $converterwrittenVersionn = JsonTypeConverter2.asNullable(
    $converterwrittenVersion,
  );
  static JsonTypeConverter2<ChordVersion, String, String>
  $convertershownVersion = const EnumNameConverter<ChordVersion>(
    ChordVersion.values,
  );
  static JsonTypeConverter2<ChordVersion?, String?, String?>
  $convertershownVersionn = JsonTypeConverter2.asNullable(
    $convertershownVersion,
  );
}

class SongRow extends DataClass implements Insertable<SongRow> {
  final int id;
  final String title;
  final SourceKind sourceKind;
  final String uriOrVideoId;
  final int addedAtMs;
  final int? lastOpenedAtMs;
  final String? artist;
  final String? note;
  final int? folderId;
  final ChordVersion? writtenVersion;
  final ChordVersion? shownVersion;
  final int? transposeSemitones;
  const SongRow({
    required this.id,
    required this.title,
    required this.sourceKind,
    required this.uriOrVideoId,
    required this.addedAtMs,
    this.lastOpenedAtMs,
    this.artist,
    this.note,
    this.folderId,
    this.writtenVersion,
    this.shownVersion,
    this.transposeSemitones,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    {
      map['source_kind'] = Variable<String>(
        $SongsTable.$convertersourceKind.toSql(sourceKind),
      );
    }
    map['uri_or_video_id'] = Variable<String>(uriOrVideoId);
    map['added_at_ms'] = Variable<int>(addedAtMs);
    if (!nullToAbsent || lastOpenedAtMs != null) {
      map['last_opened_at_ms'] = Variable<int>(lastOpenedAtMs);
    }
    if (!nullToAbsent || artist != null) {
      map['artist'] = Variable<String>(artist);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || folderId != null) {
      map['folder_id'] = Variable<int>(folderId);
    }
    if (!nullToAbsent || writtenVersion != null) {
      map['written_version'] = Variable<String>(
        $SongsTable.$converterwrittenVersionn.toSql(writtenVersion),
      );
    }
    if (!nullToAbsent || shownVersion != null) {
      map['shown_version'] = Variable<String>(
        $SongsTable.$convertershownVersionn.toSql(shownVersion),
      );
    }
    if (!nullToAbsent || transposeSemitones != null) {
      map['transpose_semitones'] = Variable<int>(transposeSemitones);
    }
    return map;
  }

  SongsCompanion toCompanion(bool nullToAbsent) {
    return SongsCompanion(
      id: Value(id),
      title: Value(title),
      sourceKind: Value(sourceKind),
      uriOrVideoId: Value(uriOrVideoId),
      addedAtMs: Value(addedAtMs),
      lastOpenedAtMs: lastOpenedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpenedAtMs),
      artist: artist == null && nullToAbsent
          ? const Value.absent()
          : Value(artist),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      folderId: folderId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderId),
      writtenVersion: writtenVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(writtenVersion),
      shownVersion: shownVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(shownVersion),
      transposeSemitones: transposeSemitones == null && nullToAbsent
          ? const Value.absent()
          : Value(transposeSemitones),
    );
  }

  factory SongRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongRow(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      sourceKind: $SongsTable.$convertersourceKind.fromJson(
        serializer.fromJson<String>(json['sourceKind']),
      ),
      uriOrVideoId: serializer.fromJson<String>(json['uriOrVideoId']),
      addedAtMs: serializer.fromJson<int>(json['addedAtMs']),
      lastOpenedAtMs: serializer.fromJson<int?>(json['lastOpenedAtMs']),
      artist: serializer.fromJson<String?>(json['artist']),
      note: serializer.fromJson<String?>(json['note']),
      folderId: serializer.fromJson<int?>(json['folderId']),
      writtenVersion: $SongsTable.$converterwrittenVersionn.fromJson(
        serializer.fromJson<String?>(json['writtenVersion']),
      ),
      shownVersion: $SongsTable.$convertershownVersionn.fromJson(
        serializer.fromJson<String?>(json['shownVersion']),
      ),
      transposeSemitones: serializer.fromJson<int?>(json['transposeSemitones']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'sourceKind': serializer.toJson<String>(
        $SongsTable.$convertersourceKind.toJson(sourceKind),
      ),
      'uriOrVideoId': serializer.toJson<String>(uriOrVideoId),
      'addedAtMs': serializer.toJson<int>(addedAtMs),
      'lastOpenedAtMs': serializer.toJson<int?>(lastOpenedAtMs),
      'artist': serializer.toJson<String?>(artist),
      'note': serializer.toJson<String?>(note),
      'folderId': serializer.toJson<int?>(folderId),
      'writtenVersion': serializer.toJson<String?>(
        $SongsTable.$converterwrittenVersionn.toJson(writtenVersion),
      ),
      'shownVersion': serializer.toJson<String?>(
        $SongsTable.$convertershownVersionn.toJson(shownVersion),
      ),
      'transposeSemitones': serializer.toJson<int?>(transposeSemitones),
    };
  }

  SongRow copyWith({
    int? id,
    String? title,
    SourceKind? sourceKind,
    String? uriOrVideoId,
    int? addedAtMs,
    Value<int?> lastOpenedAtMs = const Value.absent(),
    Value<String?> artist = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<int?> folderId = const Value.absent(),
    Value<ChordVersion?> writtenVersion = const Value.absent(),
    Value<ChordVersion?> shownVersion = const Value.absent(),
    Value<int?> transposeSemitones = const Value.absent(),
  }) => SongRow(
    id: id ?? this.id,
    title: title ?? this.title,
    sourceKind: sourceKind ?? this.sourceKind,
    uriOrVideoId: uriOrVideoId ?? this.uriOrVideoId,
    addedAtMs: addedAtMs ?? this.addedAtMs,
    lastOpenedAtMs: lastOpenedAtMs.present
        ? lastOpenedAtMs.value
        : this.lastOpenedAtMs,
    artist: artist.present ? artist.value : this.artist,
    note: note.present ? note.value : this.note,
    folderId: folderId.present ? folderId.value : this.folderId,
    writtenVersion: writtenVersion.present
        ? writtenVersion.value
        : this.writtenVersion,
    shownVersion: shownVersion.present ? shownVersion.value : this.shownVersion,
    transposeSemitones: transposeSemitones.present
        ? transposeSemitones.value
        : this.transposeSemitones,
  );
  SongRow copyWithCompanion(SongsCompanion data) {
    return SongRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      sourceKind: data.sourceKind.present
          ? data.sourceKind.value
          : this.sourceKind,
      uriOrVideoId: data.uriOrVideoId.present
          ? data.uriOrVideoId.value
          : this.uriOrVideoId,
      addedAtMs: data.addedAtMs.present ? data.addedAtMs.value : this.addedAtMs,
      lastOpenedAtMs: data.lastOpenedAtMs.present
          ? data.lastOpenedAtMs.value
          : this.lastOpenedAtMs,
      artist: data.artist.present ? data.artist.value : this.artist,
      note: data.note.present ? data.note.value : this.note,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
      writtenVersion: data.writtenVersion.present
          ? data.writtenVersion.value
          : this.writtenVersion,
      shownVersion: data.shownVersion.present
          ? data.shownVersion.value
          : this.shownVersion,
      transposeSemitones: data.transposeSemitones.present
          ? data.transposeSemitones.value
          : this.transposeSemitones,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('uriOrVideoId: $uriOrVideoId, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('lastOpenedAtMs: $lastOpenedAtMs, ')
          ..write('artist: $artist, ')
          ..write('note: $note, ')
          ..write('folderId: $folderId, ')
          ..write('writtenVersion: $writtenVersion, ')
          ..write('shownVersion: $shownVersion, ')
          ..write('transposeSemitones: $transposeSemitones')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    sourceKind,
    uriOrVideoId,
    addedAtMs,
    lastOpenedAtMs,
    artist,
    note,
    folderId,
    writtenVersion,
    shownVersion,
    transposeSemitones,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.sourceKind == this.sourceKind &&
          other.uriOrVideoId == this.uriOrVideoId &&
          other.addedAtMs == this.addedAtMs &&
          other.lastOpenedAtMs == this.lastOpenedAtMs &&
          other.artist == this.artist &&
          other.note == this.note &&
          other.folderId == this.folderId &&
          other.writtenVersion == this.writtenVersion &&
          other.shownVersion == this.shownVersion &&
          other.transposeSemitones == this.transposeSemitones);
}

class SongsCompanion extends UpdateCompanion<SongRow> {
  final Value<int> id;
  final Value<String> title;
  final Value<SourceKind> sourceKind;
  final Value<String> uriOrVideoId;
  final Value<int> addedAtMs;
  final Value<int?> lastOpenedAtMs;
  final Value<String?> artist;
  final Value<String?> note;
  final Value<int?> folderId;
  final Value<ChordVersion?> writtenVersion;
  final Value<ChordVersion?> shownVersion;
  final Value<int?> transposeSemitones;
  const SongsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.sourceKind = const Value.absent(),
    this.uriOrVideoId = const Value.absent(),
    this.addedAtMs = const Value.absent(),
    this.lastOpenedAtMs = const Value.absent(),
    this.artist = const Value.absent(),
    this.note = const Value.absent(),
    this.folderId = const Value.absent(),
    this.writtenVersion = const Value.absent(),
    this.shownVersion = const Value.absent(),
    this.transposeSemitones = const Value.absent(),
  });
  SongsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required SourceKind sourceKind,
    required String uriOrVideoId,
    required int addedAtMs,
    this.lastOpenedAtMs = const Value.absent(),
    this.artist = const Value.absent(),
    this.note = const Value.absent(),
    this.folderId = const Value.absent(),
    this.writtenVersion = const Value.absent(),
    this.shownVersion = const Value.absent(),
    this.transposeSemitones = const Value.absent(),
  }) : title = Value(title),
       sourceKind = Value(sourceKind),
       uriOrVideoId = Value(uriOrVideoId),
       addedAtMs = Value(addedAtMs);
  static Insertable<SongRow> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? sourceKind,
    Expression<String>? uriOrVideoId,
    Expression<int>? addedAtMs,
    Expression<int>? lastOpenedAtMs,
    Expression<String>? artist,
    Expression<String>? note,
    Expression<int>? folderId,
    Expression<String>? writtenVersion,
    Expression<String>? shownVersion,
    Expression<int>? transposeSemitones,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (sourceKind != null) 'source_kind': sourceKind,
      if (uriOrVideoId != null) 'uri_or_video_id': uriOrVideoId,
      if (addedAtMs != null) 'added_at_ms': addedAtMs,
      if (lastOpenedAtMs != null) 'last_opened_at_ms': lastOpenedAtMs,
      if (artist != null) 'artist': artist,
      if (note != null) 'note': note,
      if (folderId != null) 'folder_id': folderId,
      if (writtenVersion != null) 'written_version': writtenVersion,
      if (shownVersion != null) 'shown_version': shownVersion,
      if (transposeSemitones != null) 'transpose_semitones': transposeSemitones,
    });
  }

  SongsCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<SourceKind>? sourceKind,
    Value<String>? uriOrVideoId,
    Value<int>? addedAtMs,
    Value<int?>? lastOpenedAtMs,
    Value<String?>? artist,
    Value<String?>? note,
    Value<int?>? folderId,
    Value<ChordVersion?>? writtenVersion,
    Value<ChordVersion?>? shownVersion,
    Value<int?>? transposeSemitones,
  }) {
    return SongsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      sourceKind: sourceKind ?? this.sourceKind,
      uriOrVideoId: uriOrVideoId ?? this.uriOrVideoId,
      addedAtMs: addedAtMs ?? this.addedAtMs,
      lastOpenedAtMs: lastOpenedAtMs ?? this.lastOpenedAtMs,
      artist: artist ?? this.artist,
      note: note ?? this.note,
      folderId: folderId ?? this.folderId,
      writtenVersion: writtenVersion ?? this.writtenVersion,
      shownVersion: shownVersion ?? this.shownVersion,
      transposeSemitones: transposeSemitones ?? this.transposeSemitones,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (sourceKind.present) {
      map['source_kind'] = Variable<String>(
        $SongsTable.$convertersourceKind.toSql(sourceKind.value),
      );
    }
    if (uriOrVideoId.present) {
      map['uri_or_video_id'] = Variable<String>(uriOrVideoId.value);
    }
    if (addedAtMs.present) {
      map['added_at_ms'] = Variable<int>(addedAtMs.value);
    }
    if (lastOpenedAtMs.present) {
      map['last_opened_at_ms'] = Variable<int>(lastOpenedAtMs.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<int>(folderId.value);
    }
    if (writtenVersion.present) {
      map['written_version'] = Variable<String>(
        $SongsTable.$converterwrittenVersionn.toSql(writtenVersion.value),
      );
    }
    if (shownVersion.present) {
      map['shown_version'] = Variable<String>(
        $SongsTable.$convertershownVersionn.toSql(shownVersion.value),
      );
    }
    if (transposeSemitones.present) {
      map['transpose_semitones'] = Variable<int>(transposeSemitones.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('uriOrVideoId: $uriOrVideoId, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('lastOpenedAtMs: $lastOpenedAtMs, ')
          ..write('artist: $artist, ')
          ..write('note: $note, ')
          ..write('folderId: $folderId, ')
          ..write('writtenVersion: $writtenVersion, ')
          ..write('shownVersion: $shownVersion, ')
          ..write('transposeSemitones: $transposeSemitones')
          ..write(')'))
        .toString();
  }
}

class $MarkersTable extends Markers with TableInfo<$MarkersTable, MarkerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MarkersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, songId, positionMs, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'markers';
  @override
  VerificationContext validateIntegrity(
    Insertable<MarkerRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMsMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MarkerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MarkerRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
    );
  }

  @override
  $MarkersTable createAlias(String alias) {
    return $MarkersTable(attachedDatabase, alias);
  }
}

class MarkerRow extends DataClass implements Insertable<MarkerRow> {
  final int id;
  final int songId;
  final int positionMs;
  final String? name;
  const MarkerRow({
    required this.id,
    required this.songId,
    required this.positionMs,
    this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['song_id'] = Variable<int>(songId);
    map['position_ms'] = Variable<int>(positionMs);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    return map;
  }

  MarkersCompanion toCompanion(bool nullToAbsent) {
    return MarkersCompanion(
      id: Value(id),
      songId: Value(songId),
      positionMs: Value(positionMs),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
    );
  }

  factory MarkerRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MarkerRow(
      id: serializer.fromJson<int>(json['id']),
      songId: serializer.fromJson<int>(json['songId']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      name: serializer.fromJson<String?>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songId': serializer.toJson<int>(songId),
      'positionMs': serializer.toJson<int>(positionMs),
      'name': serializer.toJson<String?>(name),
    };
  }

  MarkerRow copyWith({
    int? id,
    int? songId,
    int? positionMs,
    Value<String?> name = const Value.absent(),
  }) => MarkerRow(
    id: id ?? this.id,
    songId: songId ?? this.songId,
    positionMs: positionMs ?? this.positionMs,
    name: name.present ? name.value : this.name,
  );
  MarkerRow copyWithCompanion(MarkersCompanion data) {
    return MarkerRow(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MarkerRow(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('positionMs: $positionMs, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, songId, positionMs, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MarkerRow &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.positionMs == this.positionMs &&
          other.name == this.name);
}

class MarkersCompanion extends UpdateCompanion<MarkerRow> {
  final Value<int> id;
  final Value<int> songId;
  final Value<int> positionMs;
  final Value<String?> name;
  const MarkersCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.name = const Value.absent(),
  });
  MarkersCompanion.insert({
    this.id = const Value.absent(),
    required int songId,
    required int positionMs,
    this.name = const Value.absent(),
  }) : songId = Value(songId),
       positionMs = Value(positionMs);
  static Insertable<MarkerRow> custom({
    Expression<int>? id,
    Expression<int>? songId,
    Expression<int>? positionMs,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (positionMs != null) 'position_ms': positionMs,
      if (name != null) 'name': name,
    });
  }

  MarkersCompanion copyWith({
    Value<int>? id,
    Value<int>? songId,
    Value<int>? positionMs,
    Value<String?>? name,
  }) {
    return MarkersCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      positionMs: positionMs ?? this.positionMs,
      name: name ?? this.name,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MarkersCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('positionMs: $positionMs, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $LoopsTable extends Loops with TableInfo<$LoopsTable, LoopRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LoopsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMarkerIdMeta = const VerificationMeta(
    'startMarkerId',
  );
  @override
  late final GeneratedColumn<int> startMarkerId = GeneratedColumn<int>(
    'start_marker_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES markers (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _endMarkerIdMeta = const VerificationMeta(
    'endMarkerId',
  );
  @override
  late final GeneratedColumn<int> endMarkerId = GeneratedColumn<int>(
    'end_marker_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES markers (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    songId,
    startMs,
    endMs,
    startMarkerId,
    endMarkerId,
    name,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'loops';
  @override
  VerificationContext validateIntegrity(
    Insertable<LoopRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    if (data.containsKey('start_marker_id')) {
      context.handle(
        _startMarkerIdMeta,
        startMarkerId.isAcceptableOrUnknown(
          data['start_marker_id']!,
          _startMarkerIdMeta,
        ),
      );
    }
    if (data.containsKey('end_marker_id')) {
      context.handle(
        _endMarkerIdMeta,
        endMarkerId.isAcceptableOrUnknown(
          data['end_marker_id']!,
          _endMarkerIdMeta,
        ),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LoopRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LoopRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
      startMarkerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_marker_id'],
      ),
      endMarkerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_marker_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
    );
  }

  @override
  $LoopsTable createAlias(String alias) {
    return $LoopsTable(attachedDatabase, alias);
  }
}

class LoopRow extends DataClass implements Insertable<LoopRow> {
  final int id;
  final int songId;
  final int startMs;
  final int endMs;
  final int? startMarkerId;
  final int? endMarkerId;
  final String? name;
  const LoopRow({
    required this.id,
    required this.songId,
    required this.startMs,
    required this.endMs,
    this.startMarkerId,
    this.endMarkerId,
    this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['song_id'] = Variable<int>(songId);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    if (!nullToAbsent || startMarkerId != null) {
      map['start_marker_id'] = Variable<int>(startMarkerId);
    }
    if (!nullToAbsent || endMarkerId != null) {
      map['end_marker_id'] = Variable<int>(endMarkerId);
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    return map;
  }

  LoopsCompanion toCompanion(bool nullToAbsent) {
    return LoopsCompanion(
      id: Value(id),
      songId: Value(songId),
      startMs: Value(startMs),
      endMs: Value(endMs),
      startMarkerId: startMarkerId == null && nullToAbsent
          ? const Value.absent()
          : Value(startMarkerId),
      endMarkerId: endMarkerId == null && nullToAbsent
          ? const Value.absent()
          : Value(endMarkerId),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
    );
  }

  factory LoopRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LoopRow(
      id: serializer.fromJson<int>(json['id']),
      songId: serializer.fromJson<int>(json['songId']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      startMarkerId: serializer.fromJson<int?>(json['startMarkerId']),
      endMarkerId: serializer.fromJson<int?>(json['endMarkerId']),
      name: serializer.fromJson<String?>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songId': serializer.toJson<int>(songId),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'startMarkerId': serializer.toJson<int?>(startMarkerId),
      'endMarkerId': serializer.toJson<int?>(endMarkerId),
      'name': serializer.toJson<String?>(name),
    };
  }

  LoopRow copyWith({
    int? id,
    int? songId,
    int? startMs,
    int? endMs,
    Value<int?> startMarkerId = const Value.absent(),
    Value<int?> endMarkerId = const Value.absent(),
    Value<String?> name = const Value.absent(),
  }) => LoopRow(
    id: id ?? this.id,
    songId: songId ?? this.songId,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    startMarkerId: startMarkerId.present
        ? startMarkerId.value
        : this.startMarkerId,
    endMarkerId: endMarkerId.present ? endMarkerId.value : this.endMarkerId,
    name: name.present ? name.value : this.name,
  );
  LoopRow copyWithCompanion(LoopsCompanion data) {
    return LoopRow(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      startMarkerId: data.startMarkerId.present
          ? data.startMarkerId.value
          : this.startMarkerId,
      endMarkerId: data.endMarkerId.present
          ? data.endMarkerId.value
          : this.endMarkerId,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LoopRow(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('startMarkerId: $startMarkerId, ')
          ..write('endMarkerId: $endMarkerId, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, songId, startMs, endMs, startMarkerId, endMarkerId, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LoopRow &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.startMarkerId == this.startMarkerId &&
          other.endMarkerId == this.endMarkerId &&
          other.name == this.name);
}

class LoopsCompanion extends UpdateCompanion<LoopRow> {
  final Value<int> id;
  final Value<int> songId;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<int?> startMarkerId;
  final Value<int?> endMarkerId;
  final Value<String?> name;
  const LoopsCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.startMarkerId = const Value.absent(),
    this.endMarkerId = const Value.absent(),
    this.name = const Value.absent(),
  });
  LoopsCompanion.insert({
    this.id = const Value.absent(),
    required int songId,
    required int startMs,
    required int endMs,
    this.startMarkerId = const Value.absent(),
    this.endMarkerId = const Value.absent(),
    this.name = const Value.absent(),
  }) : songId = Value(songId),
       startMs = Value(startMs),
       endMs = Value(endMs);
  static Insertable<LoopRow> custom({
    Expression<int>? id,
    Expression<int>? songId,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<int>? startMarkerId,
    Expression<int>? endMarkerId,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (startMarkerId != null) 'start_marker_id': startMarkerId,
      if (endMarkerId != null) 'end_marker_id': endMarkerId,
      if (name != null) 'name': name,
    });
  }

  LoopsCompanion copyWith({
    Value<int>? id,
    Value<int>? songId,
    Value<int>? startMs,
    Value<int>? endMs,
    Value<int?>? startMarkerId,
    Value<int?>? endMarkerId,
    Value<String?>? name,
  }) {
    return LoopsCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      startMarkerId: startMarkerId ?? this.startMarkerId,
      endMarkerId: endMarkerId ?? this.endMarkerId,
      name: name ?? this.name,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (startMarkerId.present) {
      map['start_marker_id'] = Variable<int>(startMarkerId.value);
    }
    if (endMarkerId.present) {
      map['end_marker_id'] = Variable<int>(endMarkerId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LoopsCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('startMarkerId: $startMarkerId, ')
          ..write('endMarkerId: $endMarkerId, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $ChordsTable extends Chords with TableInfo<$ChordsTable, ChordRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rootMeta = const VerificationMeta('root');
  @override
  late final GeneratedColumn<String> root = GeneratedColumn<String>(
    'root',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChordQuality, String> quality =
      GeneratedColumn<String>(
        'quality',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ChordQuality>($ChordsTable.$converterquality);
  @override
  List<GeneratedColumn> get $columns => [id, songId, positionMs, root, quality];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chords';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChordRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMsMeta);
    }
    if (data.containsKey('root')) {
      context.handle(
        _rootMeta,
        root.isAcceptableOrUnknown(data['root']!, _rootMeta),
      );
    } else if (isInserting) {
      context.missing(_rootMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChordRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChordRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      root: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}root'],
      )!,
      quality: $ChordsTable.$converterquality.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}quality'],
        )!,
      ),
    );
  }

  @override
  $ChordsTable createAlias(String alias) {
    return $ChordsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ChordQuality, String, String> $converterquality =
      const EnumNameConverter<ChordQuality>(ChordQuality.values);
}

class ChordRow extends DataClass implements Insertable<ChordRow> {
  final int id;
  final int songId;
  final int positionMs;
  final String root;
  final ChordQuality quality;
  const ChordRow({
    required this.id,
    required this.songId,
    required this.positionMs,
    required this.root,
    required this.quality,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['song_id'] = Variable<int>(songId);
    map['position_ms'] = Variable<int>(positionMs);
    map['root'] = Variable<String>(root);
    {
      map['quality'] = Variable<String>(
        $ChordsTable.$converterquality.toSql(quality),
      );
    }
    return map;
  }

  ChordsCompanion toCompanion(bool nullToAbsent) {
    return ChordsCompanion(
      id: Value(id),
      songId: Value(songId),
      positionMs: Value(positionMs),
      root: Value(root),
      quality: Value(quality),
    );
  }

  factory ChordRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChordRow(
      id: serializer.fromJson<int>(json['id']),
      songId: serializer.fromJson<int>(json['songId']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      root: serializer.fromJson<String>(json['root']),
      quality: $ChordsTable.$converterquality.fromJson(
        serializer.fromJson<String>(json['quality']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songId': serializer.toJson<int>(songId),
      'positionMs': serializer.toJson<int>(positionMs),
      'root': serializer.toJson<String>(root),
      'quality': serializer.toJson<String>(
        $ChordsTable.$converterquality.toJson(quality),
      ),
    };
  }

  ChordRow copyWith({
    int? id,
    int? songId,
    int? positionMs,
    String? root,
    ChordQuality? quality,
  }) => ChordRow(
    id: id ?? this.id,
    songId: songId ?? this.songId,
    positionMs: positionMs ?? this.positionMs,
    root: root ?? this.root,
    quality: quality ?? this.quality,
  );
  ChordRow copyWithCompanion(ChordsCompanion data) {
    return ChordRow(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      root: data.root.present ? data.root.value : this.root,
      quality: data.quality.present ? data.quality.value : this.quality,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChordRow(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('positionMs: $positionMs, ')
          ..write('root: $root, ')
          ..write('quality: $quality')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, songId, positionMs, root, quality);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChordRow &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.positionMs == this.positionMs &&
          other.root == this.root &&
          other.quality == this.quality);
}

class ChordsCompanion extends UpdateCompanion<ChordRow> {
  final Value<int> id;
  final Value<int> songId;
  final Value<int> positionMs;
  final Value<String> root;
  final Value<ChordQuality> quality;
  const ChordsCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.root = const Value.absent(),
    this.quality = const Value.absent(),
  });
  ChordsCompanion.insert({
    this.id = const Value.absent(),
    required int songId,
    required int positionMs,
    required String root,
    required ChordQuality quality,
  }) : songId = Value(songId),
       positionMs = Value(positionMs),
       root = Value(root),
       quality = Value(quality);
  static Insertable<ChordRow> custom({
    Expression<int>? id,
    Expression<int>? songId,
    Expression<int>? positionMs,
    Expression<String>? root,
    Expression<String>? quality,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (positionMs != null) 'position_ms': positionMs,
      if (root != null) 'root': root,
      if (quality != null) 'quality': quality,
    });
  }

  ChordsCompanion copyWith({
    Value<int>? id,
    Value<int>? songId,
    Value<int>? positionMs,
    Value<String>? root,
    Value<ChordQuality>? quality,
  }) {
    return ChordsCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      positionMs: positionMs ?? this.positionMs,
      root: root ?? this.root,
      quality: quality ?? this.quality,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (root.present) {
      map['root'] = Variable<String>(root.value);
    }
    if (quality.present) {
      map['quality'] = Variable<String>(
        $ChordsTable.$converterquality.toSql(quality.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChordsCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('positionMs: $positionMs, ')
          ..write('root: $root, ')
          ..write('quality: $quality')
          ..write(')'))
        .toString();
  }
}

abstract class _$LooprDatabase extends GeneratedDatabase {
  _$LooprDatabase(QueryExecutor e) : super(e);
  $LooprDatabaseManager get managers => $LooprDatabaseManager(this);
  late final $FoldersTable folders = $FoldersTable(this);
  late final $SongsTable songs = $SongsTable(this);
  late final $MarkersTable markers = $MarkersTable(this);
  late final $LoopsTable loops = $LoopsTable(this);
  late final $ChordsTable chords = $ChordsTable(this);
  late final Index markersBySong = Index(
    'markers_by_song',
    'CREATE INDEX markers_by_song ON markers (song_id, position_ms)',
  );
  late final Index loopsBySong = Index(
    'loops_by_song',
    'CREATE INDEX loops_by_song ON loops (song_id, start_ms)',
  );
  late final Index chordsBySong = Index(
    'chords_by_song',
    'CREATE INDEX chords_by_song ON chords (song_id, position_ms)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    folders,
    songs,
    markers,
    loops,
    chords,
    markersBySong,
    loopsBySong,
    chordsBySong,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'folders',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('folders', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'folders',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('songs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('markers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('loops', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'markers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('loops', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'markers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('loops', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('chords', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$FoldersTableCreateCompanionBuilder = FoldersCompanion Function({
  Value<int> id,
  required String name,
  Value<int?> parentId,
});
typedef $$FoldersTableUpdateCompanionBuilder = FoldersCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<int?> parentId,
});

final class $$FoldersTableReferences
    extends BaseReferences<_$LooprDatabase, $FoldersTable, FolderRow> {
  $$FoldersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FoldersTable _parentIdTable(_$LooprDatabase db) =>
      db.folders.createAlias('folders__parent_id__folders__id');

  $$FoldersTableProcessedTableManager? get parentId {
    final $_column = $_itemColumn<int>('parent_id');
    if ($_column == null) return null;
    final manager = $$FoldersTableTableManager(
      $_db,
      $_db.folders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SongsTable, List<SongRow>> _songsRefsTable(
    _$LooprDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.songs,
    aliasName: 'folders__id__songs__folder_id',
  );

  $$SongsTableProcessedTableManager get songsRefs {
    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.folderId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_songsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FoldersTableFilterComposer
    extends Composer<_$LooprDatabase, $FoldersTable> {
  $$FoldersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  $$FoldersTableFilterComposer get parentId {
    final $$FoldersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableFilterComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> songsRefs(
    Expression<bool> Function($$SongsTableFilterComposer f) f,
  ) {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.folderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FoldersTableOrderingComposer
    extends Composer<_$LooprDatabase, $FoldersTable> {
  $$FoldersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  $$FoldersTableOrderingComposer get parentId {
    final $$FoldersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableOrderingComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FoldersTableAnnotationComposer
    extends Composer<_$LooprDatabase, $FoldersTable> {
  $$FoldersTableAnnotationComposer({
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

  $$FoldersTableAnnotationComposer get parentId {
    final $$FoldersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableAnnotationComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> songsRefs<T extends Object>(
    Expression<T> Function($$SongsTableAnnotationComposer a) f,
  ) {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.folderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FoldersTableTableManager
    extends
        RootTableManager<
          _$LooprDatabase,
          $FoldersTable,
          FolderRow,
          $$FoldersTableFilterComposer,
          $$FoldersTableOrderingComposer,
          $$FoldersTableAnnotationComposer,
          $$FoldersTableCreateCompanionBuilder,
          $$FoldersTableUpdateCompanionBuilder,
          (FolderRow, $$FoldersTableReferences),
          FolderRow,
          PrefetchHooks Function({bool parentId, bool songsRefs})
        > {
  $$FoldersTableTableManager(_$LooprDatabase db, $FoldersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int?> parentId = const Value.absent(),
          }) => FoldersCompanion(id: id, name: name, parentId: parentId),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<int?> parentId = const Value.absent(),
          }) => FoldersCompanion.insert(id: id, name: name, parentId: parentId),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FoldersTable, FolderRow>(table),
                  $$FoldersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({parentId = false, songsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (songsRefs) db.songs],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (parentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.parentId,
                        referencedTable: $$FoldersTableReferences
                            ._parentIdTable(db),
                        referencedColumn: $$FoldersTableReferences
                            ._parentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (songsRefs)
                    await $_getPrefetchedDataByColumns<
                      FolderRow,
                      $FoldersTable,
                      SongRow,
                      $SongsTable
                    >(
                      currentTable: table,
                      referencedTable: $$FoldersTableReferences._songsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$FoldersTableReferences(db, table, p0).songsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'folder_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$FoldersTableProcessedTableManager =
    ProcessedTableManager<
      _$LooprDatabase,
      $FoldersTable,
      FolderRow,
      $$FoldersTableFilterComposer,
      $$FoldersTableOrderingComposer,
      $$FoldersTableAnnotationComposer,
      $$FoldersTableCreateCompanionBuilder,
      $$FoldersTableUpdateCompanionBuilder,
      (FolderRow, $$FoldersTableReferences),
      FolderRow,
      PrefetchHooks Function({bool parentId, bool songsRefs})
    >;
typedef $$SongsTableCreateCompanionBuilder = SongsCompanion Function({
  Value<int> id,
  required String title,
  required SourceKind sourceKind,
  required String uriOrVideoId,
  required int addedAtMs,
  Value<int?> lastOpenedAtMs,
  Value<String?> artist,
  Value<String?> note,
  Value<int?> folderId,
  Value<ChordVersion?> writtenVersion,
  Value<ChordVersion?> shownVersion,
  Value<int?> transposeSemitones,
});
typedef $$SongsTableUpdateCompanionBuilder = SongsCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<SourceKind> sourceKind,
  Value<String> uriOrVideoId,
  Value<int> addedAtMs,
  Value<int?> lastOpenedAtMs,
  Value<String?> artist,
  Value<String?> note,
  Value<int?> folderId,
  Value<ChordVersion?> writtenVersion,
  Value<ChordVersion?> shownVersion,
  Value<int?> transposeSemitones,
});

final class $$SongsTableReferences
    extends BaseReferences<_$LooprDatabase, $SongsTable, SongRow> {
  $$SongsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FoldersTable _folderIdTable(_$LooprDatabase db) =>
      db.folders.createAlias('songs__folder_id__folders__id');

  $$FoldersTableProcessedTableManager? get folderId {
    final $_column = $_itemColumn<int>('folder_id');
    if ($_column == null) return null;
    final manager = $$FoldersTableTableManager(
      $_db,
      $_db.folders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_folderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MarkersTable, List<MarkerRow>> _markersRefsTable(
    _$LooprDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.markers,
    aliasName: 'songs__id__markers__song_id',
  );

  $$MarkersTableProcessedTableManager get markersRefs {
    final manager = $$MarkersTableTableManager(
      $_db,
      $_db.markers,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_markersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LoopsTable, List<LoopRow>> _loopsRefsTable(
    _$LooprDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.loops,
    aliasName: 'songs__id__loops__song_id',
  );

  $$LoopsTableProcessedTableManager get loopsRefs {
    final manager = $$LoopsTableTableManager(
      $_db,
      $_db.loops,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_loopsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ChordsTable, List<ChordRow>> _chordsRefsTable(
    _$LooprDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.chords,
    aliasName: 'songs__id__chords__song_id',
  );

  $$ChordsTableProcessedTableManager get chordsRefs {
    final manager = $$ChordsTableTableManager(
      $_db,
      $_db.chords,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_chordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SongsTableFilterComposer
    extends Composer<_$LooprDatabase, $SongsTable> {
  $$SongsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SourceKind, SourceKind, String>
  get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get uriOrVideoId => $composableBuilder(
    column: $table.uriOrVideoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastOpenedAtMs => $composableBuilder(
    column: $table.lastOpenedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ChordVersion?, ChordVersion, String>
  get writtenVersion => $composableBuilder(
    column: $table.writtenVersion,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<ChordVersion?, ChordVersion, String>
  get shownVersion => $composableBuilder(
    column: $table.shownVersion,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get transposeSemitones => $composableBuilder(
    column: $table.transposeSemitones,
    builder: (column) => ColumnFilters(column),
  );

  $$FoldersTableFilterComposer get folderId {
    final $$FoldersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableFilterComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> markersRefs(
    Expression<bool> Function($$MarkersTableFilterComposer f) f,
  ) {
    final $$MarkersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.markers,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkersTableFilterComposer(
            $db: $db,
            $table: $db.markers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> loopsRefs(
    Expression<bool> Function($$LoopsTableFilterComposer f) f,
  ) {
    final $$LoopsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loops,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LoopsTableFilterComposer(
            $db: $db,
            $table: $db.loops,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> chordsRefs(
    Expression<bool> Function($$ChordsTableFilterComposer f) f,
  ) {
    final $$ChordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chords,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChordsTableFilterComposer(
            $db: $db,
            $table: $db.chords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SongsTableOrderingComposer
    extends Composer<_$LooprDatabase, $SongsTable> {
  $$SongsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceKind => $composableBuilder(
    column: $table.sourceKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uriOrVideoId => $composableBuilder(
    column: $table.uriOrVideoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastOpenedAtMs => $composableBuilder(
    column: $table.lastOpenedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get writtenVersion => $composableBuilder(
    column: $table.writtenVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shownVersion => $composableBuilder(
    column: $table.shownVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get transposeSemitones => $composableBuilder(
    column: $table.transposeSemitones,
    builder: (column) => ColumnOrderings(column),
  );

  $$FoldersTableOrderingComposer get folderId {
    final $$FoldersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableOrderingComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongsTableAnnotationComposer
    extends Composer<_$LooprDatabase, $SongsTable> {
  $$SongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SourceKind, String> get sourceKind =>
      $composableBuilder(
        column: $table.sourceKind,
        builder: (column) => column,
      );

  GeneratedColumn<String> get uriOrVideoId => $composableBuilder(
    column: $table.uriOrVideoId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get addedAtMs =>
      $composableBuilder(column: $table.addedAtMs, builder: (column) => column);

  GeneratedColumn<int> get lastOpenedAtMs => $composableBuilder(
    column: $table.lastOpenedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ChordVersion?, String> get writtenVersion =>
      $composableBuilder(
        column: $table.writtenVersion,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<ChordVersion?, String> get shownVersion =>
      $composableBuilder(
        column: $table.shownVersion,
        builder: (column) => column,
      );

  GeneratedColumn<int> get transposeSemitones => $composableBuilder(
    column: $table.transposeSemitones,
    builder: (column) => column,
  );

  $$FoldersTableAnnotationComposer get folderId {
    final $$FoldersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.folderId,
      referencedTable: $db.folders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FoldersTableAnnotationComposer(
            $db: $db,
            $table: $db.folders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> markersRefs<T extends Object>(
    Expression<T> Function($$MarkersTableAnnotationComposer a) f,
  ) {
    final $$MarkersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.markers,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkersTableAnnotationComposer(
            $db: $db,
            $table: $db.markers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> loopsRefs<T extends Object>(
    Expression<T> Function($$LoopsTableAnnotationComposer a) f,
  ) {
    final $$LoopsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loops,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LoopsTableAnnotationComposer(
            $db: $db,
            $table: $db.loops,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> chordsRefs<T extends Object>(
    Expression<T> Function($$ChordsTableAnnotationComposer a) f,
  ) {
    final $$ChordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chords,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChordsTableAnnotationComposer(
            $db: $db,
            $table: $db.chords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SongsTableTableManager
    extends
        RootTableManager<
          _$LooprDatabase,
          $SongsTable,
          SongRow,
          $$SongsTableFilterComposer,
          $$SongsTableOrderingComposer,
          $$SongsTableAnnotationComposer,
          $$SongsTableCreateCompanionBuilder,
          $$SongsTableUpdateCompanionBuilder,
          (SongRow, $$SongsTableReferences),
          SongRow,
          PrefetchHooks Function({
            bool folderId,
            bool markersRefs,
            bool loopsRefs,
            bool chordsRefs,
          })
        > {
  $$SongsTableTableManager(_$LooprDatabase db, $SongsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<SourceKind> sourceKind = const Value.absent(),
                Value<String> uriOrVideoId = const Value.absent(),
                Value<int> addedAtMs = const Value.absent(),
                Value<int?> lastOpenedAtMs = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> folderId = const Value.absent(),
                Value<ChordVersion?> writtenVersion = const Value.absent(),
                Value<ChordVersion?> shownVersion = const Value.absent(),
                Value<int?> transposeSemitones = const Value.absent(),
              }) => SongsCompanion(
                id: id,
                title: title,
                sourceKind: sourceKind,
                uriOrVideoId: uriOrVideoId,
                addedAtMs: addedAtMs,
                lastOpenedAtMs: lastOpenedAtMs,
                artist: artist,
                note: note,
                folderId: folderId,
                writtenVersion: writtenVersion,
                shownVersion: shownVersion,
                transposeSemitones: transposeSemitones,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required SourceKind sourceKind,
                required String uriOrVideoId,
                required int addedAtMs,
                Value<int?> lastOpenedAtMs = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> folderId = const Value.absent(),
                Value<ChordVersion?> writtenVersion = const Value.absent(),
                Value<ChordVersion?> shownVersion = const Value.absent(),
                Value<int?> transposeSemitones = const Value.absent(),
              }) => SongsCompanion.insert(
                id: id,
                title: title,
                sourceKind: sourceKind,
                uriOrVideoId: uriOrVideoId,
                addedAtMs: addedAtMs,
                lastOpenedAtMs: lastOpenedAtMs,
                artist: artist,
                note: note,
                folderId: folderId,
                writtenVersion: writtenVersion,
                shownVersion: shownVersion,
                transposeSemitones: transposeSemitones,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongsTable, SongRow>(table),
                  $$SongsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                folderId = false,
                markersRefs = false,
                loopsRefs = false,
                chordsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (markersRefs) db.markers,
                    if (loopsRefs) db.loops,
                    if (chordsRefs) db.chords,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (folderId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.folderId,
                            referencedTable: $$SongsTableReferences
                                ._folderIdTable(db),
                            referencedColumn: $$SongsTableReferences
                                ._folderIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (markersRefs)
                        await $_getPrefetchedDataByColumns<
                          SongRow,
                          $SongsTable,
                          MarkerRow,
                          $MarkersTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._markersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(db, table, p0).markersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (loopsRefs)
                        await $_getPrefetchedDataByColumns<
                          SongRow,
                          $SongsTable,
                          LoopRow,
                          $LoopsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._loopsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(db, table, p0).loopsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (chordsRefs)
                        await $_getPrefetchedDataByColumns<
                          SongRow,
                          $SongsTable,
                          ChordRow,
                          $ChordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._chordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(db, table, p0).chordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SongsTableProcessedTableManager =
    ProcessedTableManager<
      _$LooprDatabase,
      $SongsTable,
      SongRow,
      $$SongsTableFilterComposer,
      $$SongsTableOrderingComposer,
      $$SongsTableAnnotationComposer,
      $$SongsTableCreateCompanionBuilder,
      $$SongsTableUpdateCompanionBuilder,
      (SongRow, $$SongsTableReferences),
      SongRow,
      PrefetchHooks Function({
        bool folderId,
        bool markersRefs,
        bool loopsRefs,
        bool chordsRefs,
      })
    >;
typedef $$MarkersTableCreateCompanionBuilder = MarkersCompanion Function({
  Value<int> id,
  required int songId,
  required int positionMs,
  Value<String?> name,
});
typedef $$MarkersTableUpdateCompanionBuilder = MarkersCompanion Function({
  Value<int> id,
  Value<int> songId,
  Value<int> positionMs,
  Value<String?> name,
});

final class $$MarkersTableReferences
    extends BaseReferences<_$LooprDatabase, $MarkersTable, MarkerRow> {
  $$MarkersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$LooprDatabase db) =>
      db.songs.createAlias('markers__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$LoopsTable, List<LoopRow>>
  _loopsStartingHereTable(_$LooprDatabase db) => MultiTypedResultKey.fromTable(
    db.loops,
    aliasName: 'markers__id__loops__start_marker_id',
  );

  $$LoopsTableProcessedTableManager get loopsStartingHere {
    final manager = $$LoopsTableTableManager(
      $_db,
      $_db.loops,
    ).filter((f) => f.startMarkerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_loopsStartingHereTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LoopsTable, List<LoopRow>> _loopsEndingHereTable(
    _$LooprDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.loops,
    aliasName: 'markers__id__loops__end_marker_id',
  );

  $$LoopsTableProcessedTableManager get loopsEndingHere {
    final manager = $$LoopsTableTableManager(
      $_db,
      $_db.loops,
    ).filter((f) => f.endMarkerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_loopsEndingHereTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MarkersTableFilterComposer
    extends Composer<_$LooprDatabase, $MarkersTable> {
  $$MarkersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> loopsStartingHere(
    Expression<bool> Function($$LoopsTableFilterComposer f) f,
  ) {
    final $$LoopsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loops,
      getReferencedColumn: (t) => t.startMarkerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LoopsTableFilterComposer(
            $db: $db,
            $table: $db.loops,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> loopsEndingHere(
    Expression<bool> Function($$LoopsTableFilterComposer f) f,
  ) {
    final $$LoopsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loops,
      getReferencedColumn: (t) => t.endMarkerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LoopsTableFilterComposer(
            $db: $db,
            $table: $db.loops,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MarkersTableOrderingComposer
    extends Composer<_$LooprDatabase, $MarkersTable> {
  $$MarkersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MarkersTableAnnotationComposer
    extends Composer<_$LooprDatabase, $MarkersTable> {
  $$MarkersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> loopsStartingHere<T extends Object>(
    Expression<T> Function($$LoopsTableAnnotationComposer a) f,
  ) {
    final $$LoopsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loops,
      getReferencedColumn: (t) => t.startMarkerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LoopsTableAnnotationComposer(
            $db: $db,
            $table: $db.loops,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> loopsEndingHere<T extends Object>(
    Expression<T> Function($$LoopsTableAnnotationComposer a) f,
  ) {
    final $$LoopsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.loops,
      getReferencedColumn: (t) => t.endMarkerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LoopsTableAnnotationComposer(
            $db: $db,
            $table: $db.loops,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MarkersTableTableManager
    extends
        RootTableManager<
          _$LooprDatabase,
          $MarkersTable,
          MarkerRow,
          $$MarkersTableFilterComposer,
          $$MarkersTableOrderingComposer,
          $$MarkersTableAnnotationComposer,
          $$MarkersTableCreateCompanionBuilder,
          $$MarkersTableUpdateCompanionBuilder,
          (MarkerRow, $$MarkersTableReferences),
          MarkerRow,
          PrefetchHooks Function({
            bool songId,
            bool loopsStartingHere,
            bool loopsEndingHere,
          })
        > {
  $$MarkersTableTableManager(_$LooprDatabase db, $MarkersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MarkersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MarkersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MarkersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> songId = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<String?> name = const Value.absent(),
              }) => MarkersCompanion(
                id: id,
                songId: songId,
                positionMs: positionMs,
                name: name,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int songId,
                required int positionMs,
                Value<String?> name = const Value.absent(),
              }) => MarkersCompanion.insert(
                id: id,
                songId: songId,
                positionMs: positionMs,
                name: name,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MarkersTable, MarkerRow>(table),
                  $$MarkersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                songId = false,
                loopsStartingHere = false,
                loopsEndingHere = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (loopsStartingHere) db.loops,
                    if (loopsEndingHere) db.loops,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (songId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.songId,
                            referencedTable: $$MarkersTableReferences
                                ._songIdTable(db),
                            referencedColumn: $$MarkersTableReferences
                                ._songIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (loopsStartingHere)
                        await $_getPrefetchedDataByColumns<
                          MarkerRow,
                          $MarkersTable,
                          LoopRow,
                          $LoopsTable
                        >(
                          currentTable: table,
                          referencedTable: $$MarkersTableReferences
                              ._loopsStartingHereTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MarkersTableReferences(
                                db,
                                table,
                                p0,
                              ).loopsStartingHere,
                          currentColumn: 'id',
                          referencedColumn: 'start_marker_id',
                          typedResults: items,
                        ),
                      if (loopsEndingHere)
                        await $_getPrefetchedDataByColumns<
                          MarkerRow,
                          $MarkersTable,
                          LoopRow,
                          $LoopsTable
                        >(
                          currentTable: table,
                          referencedTable: $$MarkersTableReferences
                              ._loopsEndingHereTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MarkersTableReferences(
                                db,
                                table,
                                p0,
                              ).loopsEndingHere,
                          currentColumn: 'id',
                          referencedColumn: 'end_marker_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$MarkersTableProcessedTableManager =
    ProcessedTableManager<
      _$LooprDatabase,
      $MarkersTable,
      MarkerRow,
      $$MarkersTableFilterComposer,
      $$MarkersTableOrderingComposer,
      $$MarkersTableAnnotationComposer,
      $$MarkersTableCreateCompanionBuilder,
      $$MarkersTableUpdateCompanionBuilder,
      (MarkerRow, $$MarkersTableReferences),
      MarkerRow,
      PrefetchHooks Function({
        bool songId,
        bool loopsStartingHere,
        bool loopsEndingHere,
      })
    >;
typedef $$LoopsTableCreateCompanionBuilder = LoopsCompanion Function({
  Value<int> id,
  required int songId,
  required int startMs,
  required int endMs,
  Value<int?> startMarkerId,
  Value<int?> endMarkerId,
  Value<String?> name,
});
typedef $$LoopsTableUpdateCompanionBuilder = LoopsCompanion Function({
  Value<int> id,
  Value<int> songId,
  Value<int> startMs,
  Value<int> endMs,
  Value<int?> startMarkerId,
  Value<int?> endMarkerId,
  Value<String?> name,
});

final class $$LoopsTableReferences
    extends BaseReferences<_$LooprDatabase, $LoopsTable, LoopRow> {
  $$LoopsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$LooprDatabase db) =>
      db.songs.createAlias('loops__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MarkersTable _startMarkerIdTable(_$LooprDatabase db) =>
      db.markers.createAlias('loops__start_marker_id__markers__id');

  $$MarkersTableProcessedTableManager? get startMarkerId {
    final $_column = $_itemColumn<int>('start_marker_id');
    if ($_column == null) return null;
    final manager = $$MarkersTableTableManager(
      $_db,
      $_db.markers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_startMarkerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MarkersTable _endMarkerIdTable(_$LooprDatabase db) =>
      db.markers.createAlias('loops__end_marker_id__markers__id');

  $$MarkersTableProcessedTableManager? get endMarkerId {
    final $_column = $_itemColumn<int>('end_marker_id');
    if ($_column == null) return null;
    final manager = $$MarkersTableTableManager(
      $_db,
      $_db.markers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_endMarkerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LoopsTableFilterComposer
    extends Composer<_$LooprDatabase, $LoopsTable> {
  $$LoopsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MarkersTableFilterComposer get startMarkerId {
    final $$MarkersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.startMarkerId,
      referencedTable: $db.markers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkersTableFilterComposer(
            $db: $db,
            $table: $db.markers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MarkersTableFilterComposer get endMarkerId {
    final $$MarkersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.endMarkerId,
      referencedTable: $db.markers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkersTableFilterComposer(
            $db: $db,
            $table: $db.markers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoopsTableOrderingComposer
    extends Composer<_$LooprDatabase, $LoopsTable> {
  $$LoopsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MarkersTableOrderingComposer get startMarkerId {
    final $$MarkersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.startMarkerId,
      referencedTable: $db.markers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkersTableOrderingComposer(
            $db: $db,
            $table: $db.markers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MarkersTableOrderingComposer get endMarkerId {
    final $$MarkersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.endMarkerId,
      referencedTable: $db.markers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkersTableOrderingComposer(
            $db: $db,
            $table: $db.markers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoopsTableAnnotationComposer
    extends Composer<_$LooprDatabase, $LoopsTable> {
  $$LoopsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MarkersTableAnnotationComposer get startMarkerId {
    final $$MarkersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.startMarkerId,
      referencedTable: $db.markers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkersTableAnnotationComposer(
            $db: $db,
            $table: $db.markers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MarkersTableAnnotationComposer get endMarkerId {
    final $$MarkersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.endMarkerId,
      referencedTable: $db.markers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MarkersTableAnnotationComposer(
            $db: $db,
            $table: $db.markers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LoopsTableTableManager
    extends
        RootTableManager<
          _$LooprDatabase,
          $LoopsTable,
          LoopRow,
          $$LoopsTableFilterComposer,
          $$LoopsTableOrderingComposer,
          $$LoopsTableAnnotationComposer,
          $$LoopsTableCreateCompanionBuilder,
          $$LoopsTableUpdateCompanionBuilder,
          (LoopRow, $$LoopsTableReferences),
          LoopRow,
          PrefetchHooks Function({
            bool songId,
            bool startMarkerId,
            bool endMarkerId,
          })
        > {
  $$LoopsTableTableManager(_$LooprDatabase db, $LoopsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LoopsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LoopsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LoopsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> songId = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<int?> startMarkerId = const Value.absent(),
                Value<int?> endMarkerId = const Value.absent(),
                Value<String?> name = const Value.absent(),
              }) => LoopsCompanion(
                id: id,
                songId: songId,
                startMs: startMs,
                endMs: endMs,
                startMarkerId: startMarkerId,
                endMarkerId: endMarkerId,
                name: name,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int songId,
                required int startMs,
                required int endMs,
                Value<int?> startMarkerId = const Value.absent(),
                Value<int?> endMarkerId = const Value.absent(),
                Value<String?> name = const Value.absent(),
              }) => LoopsCompanion.insert(
                id: id,
                songId: songId,
                startMs: startMs,
                endMs: endMs,
                startMarkerId: startMarkerId,
                endMarkerId: endMarkerId,
                name: name,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LoopsTable, LoopRow>(table),
                  $$LoopsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({songId = false, startMarkerId = false, endMarkerId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (songId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.songId,
                            referencedTable: $$LoopsTableReferences
                                ._songIdTable(db),
                            referencedColumn: $$LoopsTableReferences
                                ._songIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (startMarkerId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.startMarkerId,
                            referencedTable: $$LoopsTableReferences
                                ._startMarkerIdTable(db),
                            referencedColumn: $$LoopsTableReferences
                                ._startMarkerIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (endMarkerId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.endMarkerId,
                            referencedTable: $$LoopsTableReferences
                                ._endMarkerIdTable(db),
                            referencedColumn: $$LoopsTableReferences
                                ._endMarkerIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$LoopsTableProcessedTableManager =
    ProcessedTableManager<
      _$LooprDatabase,
      $LoopsTable,
      LoopRow,
      $$LoopsTableFilterComposer,
      $$LoopsTableOrderingComposer,
      $$LoopsTableAnnotationComposer,
      $$LoopsTableCreateCompanionBuilder,
      $$LoopsTableUpdateCompanionBuilder,
      (LoopRow, $$LoopsTableReferences),
      LoopRow,
      PrefetchHooks Function({
        bool songId,
        bool startMarkerId,
        bool endMarkerId,
      })
    >;
typedef $$ChordsTableCreateCompanionBuilder = ChordsCompanion Function({
  Value<int> id,
  required int songId,
  required int positionMs,
  required String root,
  required ChordQuality quality,
});
typedef $$ChordsTableUpdateCompanionBuilder = ChordsCompanion Function({
  Value<int> id,
  Value<int> songId,
  Value<int> positionMs,
  Value<String> root,
  Value<ChordQuality> quality,
});

final class $$ChordsTableReferences
    extends BaseReferences<_$LooprDatabase, $ChordsTable, ChordRow> {
  $$ChordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$LooprDatabase db) =>
      db.songs.createAlias('chords__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ChordsTableFilterComposer
    extends Composer<_$LooprDatabase, $ChordsTable> {
  $$ChordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get root => $composableBuilder(
    column: $table.root,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ChordQuality, ChordQuality, String>
  get quality => $composableBuilder(
    column: $table.quality,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChordsTableOrderingComposer
    extends Composer<_$LooprDatabase, $ChordsTable> {
  $$ChordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get root => $composableBuilder(
    column: $table.root,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quality => $composableBuilder(
    column: $table.quality,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChordsTableAnnotationComposer
    extends Composer<_$LooprDatabase, $ChordsTable> {
  $$ChordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get root =>
      $composableBuilder(column: $table.root, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ChordQuality, String> get quality =>
      $composableBuilder(column: $table.quality, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChordsTableTableManager
    extends
        RootTableManager<
          _$LooprDatabase,
          $ChordsTable,
          ChordRow,
          $$ChordsTableFilterComposer,
          $$ChordsTableOrderingComposer,
          $$ChordsTableAnnotationComposer,
          $$ChordsTableCreateCompanionBuilder,
          $$ChordsTableUpdateCompanionBuilder,
          (ChordRow, $$ChordsTableReferences),
          ChordRow,
          PrefetchHooks Function({bool songId})
        > {
  $$ChordsTableTableManager(_$LooprDatabase db, $ChordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> songId = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<String> root = const Value.absent(),
                Value<ChordQuality> quality = const Value.absent(),
              }) => ChordsCompanion(
                id: id,
                songId: songId,
                positionMs: positionMs,
                root: root,
                quality: quality,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int songId,
                required int positionMs,
                required String root,
                required ChordQuality quality,
              }) => ChordsCompanion.insert(
                id: id,
                songId: songId,
                positionMs: positionMs,
                root: root,
                quality: quality,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChordsTable, ChordRow>(table),
                  $$ChordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.songId,
                        referencedTable: $$ChordsTableReferences._songIdTable(
                          db,
                        ),
                        referencedColumn: $$ChordsTableReferences
                            ._songIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ChordsTableProcessedTableManager =
    ProcessedTableManager<
      _$LooprDatabase,
      $ChordsTable,
      ChordRow,
      $$ChordsTableFilterComposer,
      $$ChordsTableOrderingComposer,
      $$ChordsTableAnnotationComposer,
      $$ChordsTableCreateCompanionBuilder,
      $$ChordsTableUpdateCompanionBuilder,
      (ChordRow, $$ChordsTableReferences),
      ChordRow,
      PrefetchHooks Function({bool songId})
    >;

class $LooprDatabaseManager {
  final _$LooprDatabase _db;
  $LooprDatabaseManager(this._db);
  $$FoldersTableTableManager get folders =>
      $$FoldersTableTableManager(_db, _db.folders);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db, _db.songs);
  $$MarkersTableTableManager get markers =>
      $$MarkersTableTableManager(_db, _db.markers);
  $$LoopsTableTableManager get loops =>
      $$LoopsTableTableManager(_db, _db.loops);
  $$ChordsTableTableManager get chords =>
      $$ChordsTableTableManager(_db, _db.chords);
}
