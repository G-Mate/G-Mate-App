// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SpeechSettingsTableTable extends SpeechSettingsTable
    with TableInfo<$SpeechSettingsTableTable, SpeechSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpeechSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _genderMeta = const VerificationMeta('gender');
  @override
  late final GeneratedColumn<String> gender = GeneratedColumn<String>(
    'gender',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<double> speed = GeneratedColumn<double>(
    'speed',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pitchMeta = const VerificationMeta('pitch');
  @override
  late final GeneratedColumn<int> pitch = GeneratedColumn<int>(
    'pitch',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _volumeMeta = const VerificationMeta('volume');
  @override
  late final GeneratedColumn<int> volume = GeneratedColumn<int>(
    'volume',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandWaitMsMeta = const VerificationMeta(
    'commandWaitMs',
  );
  @override
  late final GeneratedColumn<int> commandWaitMs = GeneratedColumn<int>(
    'command_wait_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(defaultCommandWaitMs),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    gender,
    speed,
    pitch,
    volume,
    commandWaitMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'speech_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpeechSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('gender')) {
      context.handle(
        _genderMeta,
        gender.isAcceptableOrUnknown(data['gender']!, _genderMeta),
      );
    } else if (isInserting) {
      context.missing(_genderMeta);
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    } else if (isInserting) {
      context.missing(_speedMeta);
    }
    if (data.containsKey('pitch')) {
      context.handle(
        _pitchMeta,
        pitch.isAcceptableOrUnknown(data['pitch']!, _pitchMeta),
      );
    } else if (isInserting) {
      context.missing(_pitchMeta);
    }
    if (data.containsKey('volume')) {
      context.handle(
        _volumeMeta,
        volume.isAcceptableOrUnknown(data['volume']!, _volumeMeta),
      );
    } else if (isInserting) {
      context.missing(_volumeMeta);
    }
    if (data.containsKey('command_wait_ms')) {
      context.handle(
        _commandWaitMsMeta,
        commandWaitMs.isAcceptableOrUnknown(
          data['command_wait_ms']!,
          _commandWaitMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpeechSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpeechSettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      gender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gender'],
      )!,
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed'],
      )!,
      pitch: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pitch'],
      )!,
      volume: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}volume'],
      )!,
      commandWaitMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}command_wait_ms'],
      )!,
    );
  }

  @override
  $SpeechSettingsTableTable createAlias(String alias) {
    return $SpeechSettingsTableTable(attachedDatabase, alias);
  }
}

class SpeechSettingsRow extends DataClass
    implements Insertable<SpeechSettingsRow> {
  final int id;
  final String gender;
  final double speed;
  final int pitch;
  final int volume;

  /// 음성 명령을 안내하기 전에 기다리는 시간 (밀리초). 스키마 2에서 추가.
  final int commandWaitMs;
  const SpeechSettingsRow({
    required this.id,
    required this.gender,
    required this.speed,
    required this.pitch,
    required this.volume,
    required this.commandWaitMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['gender'] = Variable<String>(gender);
    map['speed'] = Variable<double>(speed);
    map['pitch'] = Variable<int>(pitch);
    map['volume'] = Variable<int>(volume);
    map['command_wait_ms'] = Variable<int>(commandWaitMs);
    return map;
  }

  SpeechSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return SpeechSettingsTableCompanion(
      id: Value(id),
      gender: Value(gender),
      speed: Value(speed),
      pitch: Value(pitch),
      volume: Value(volume),
      commandWaitMs: Value(commandWaitMs),
    );
  }

  factory SpeechSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpeechSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      gender: serializer.fromJson<String>(json['gender']),
      speed: serializer.fromJson<double>(json['speed']),
      pitch: serializer.fromJson<int>(json['pitch']),
      volume: serializer.fromJson<int>(json['volume']),
      commandWaitMs: serializer.fromJson<int>(json['commandWaitMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'gender': serializer.toJson<String>(gender),
      'speed': serializer.toJson<double>(speed),
      'pitch': serializer.toJson<int>(pitch),
      'volume': serializer.toJson<int>(volume),
      'commandWaitMs': serializer.toJson<int>(commandWaitMs),
    };
  }

  SpeechSettingsRow copyWith({
    int? id,
    String? gender,
    double? speed,
    int? pitch,
    int? volume,
    int? commandWaitMs,
  }) => SpeechSettingsRow(
    id: id ?? this.id,
    gender: gender ?? this.gender,
    speed: speed ?? this.speed,
    pitch: pitch ?? this.pitch,
    volume: volume ?? this.volume,
    commandWaitMs: commandWaitMs ?? this.commandWaitMs,
  );
  SpeechSettingsRow copyWithCompanion(SpeechSettingsTableCompanion data) {
    return SpeechSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      gender: data.gender.present ? data.gender.value : this.gender,
      speed: data.speed.present ? data.speed.value : this.speed,
      pitch: data.pitch.present ? data.pitch.value : this.pitch,
      volume: data.volume.present ? data.volume.value : this.volume,
      commandWaitMs: data.commandWaitMs.present
          ? data.commandWaitMs.value
          : this.commandWaitMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpeechSettingsRow(')
          ..write('id: $id, ')
          ..write('gender: $gender, ')
          ..write('speed: $speed, ')
          ..write('pitch: $pitch, ')
          ..write('volume: $volume, ')
          ..write('commandWaitMs: $commandWaitMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, gender, speed, pitch, volume, commandWaitMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpeechSettingsRow &&
          other.id == this.id &&
          other.gender == this.gender &&
          other.speed == this.speed &&
          other.pitch == this.pitch &&
          other.volume == this.volume &&
          other.commandWaitMs == this.commandWaitMs);
}

class SpeechSettingsTableCompanion extends UpdateCompanion<SpeechSettingsRow> {
  final Value<int> id;
  final Value<String> gender;
  final Value<double> speed;
  final Value<int> pitch;
  final Value<int> volume;
  final Value<int> commandWaitMs;
  const SpeechSettingsTableCompanion({
    this.id = const Value.absent(),
    this.gender = const Value.absent(),
    this.speed = const Value.absent(),
    this.pitch = const Value.absent(),
    this.volume = const Value.absent(),
    this.commandWaitMs = const Value.absent(),
  });
  SpeechSettingsTableCompanion.insert({
    this.id = const Value.absent(),
    required String gender,
    required double speed,
    required int pitch,
    required int volume,
    this.commandWaitMs = const Value.absent(),
  }) : gender = Value(gender),
       speed = Value(speed),
       pitch = Value(pitch),
       volume = Value(volume);
  static Insertable<SpeechSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? gender,
    Expression<double>? speed,
    Expression<int>? pitch,
    Expression<int>? volume,
    Expression<int>? commandWaitMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gender != null) 'gender': gender,
      if (speed != null) 'speed': speed,
      if (pitch != null) 'pitch': pitch,
      if (volume != null) 'volume': volume,
      if (commandWaitMs != null) 'command_wait_ms': commandWaitMs,
    });
  }

  SpeechSettingsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? gender,
    Value<double>? speed,
    Value<int>? pitch,
    Value<int>? volume,
    Value<int>? commandWaitMs,
  }) {
    return SpeechSettingsTableCompanion(
      id: id ?? this.id,
      gender: gender ?? this.gender,
      speed: speed ?? this.speed,
      pitch: pitch ?? this.pitch,
      volume: volume ?? this.volume,
      commandWaitMs: commandWaitMs ?? this.commandWaitMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (gender.present) {
      map['gender'] = Variable<String>(gender.value);
    }
    if (speed.present) {
      map['speed'] = Variable<double>(speed.value);
    }
    if (pitch.present) {
      map['pitch'] = Variable<int>(pitch.value);
    }
    if (volume.present) {
      map['volume'] = Variable<int>(volume.value);
    }
    if (commandWaitMs.present) {
      map['command_wait_ms'] = Variable<int>(commandWaitMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpeechSettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('gender: $gender, ')
          ..write('speed: $speed, ')
          ..write('pitch: $pitch, ')
          ..write('volume: $volume, ')
          ..write('commandWaitMs: $commandWaitMs')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTableTable extends AppSettingsTable
    with TableInfo<$AppSettingsTableTable, AppSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _regionMeta = const VerificationMeta('region');
  @override
  late final GeneratedColumn<String> region = GeneratedColumn<String>(
    'region',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<String> speed = GeneratedColumn<String>(
    'speed',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('medium'),
  );
  static const VerificationMeta _themeMeta = const VerificationMeta('theme');
  @override
  late final GeneratedColumn<String> theme = GeneratedColumn<String>(
    'theme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('dark'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, region, speed, theme];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('region')) {
      context.handle(
        _regionMeta,
        region.isAcceptableOrUnknown(data['region']!, _regionMeta),
      );
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    }
    if (data.containsKey('theme')) {
      context.handle(
        _themeMeta,
        theme.isAcceptableOrUnknown(data['theme']!, _themeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      region: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}region'],
      ),
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}speed'],
      )!,
      theme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme'],
      )!,
    );
  }

  @override
  $AppSettingsTableTable createAlias(String alias) {
    return $AppSettingsTableTable(attachedDatabase, alias);
  }
}

class AppSettingsRow extends DataClass implements Insertable<AppSettingsRow> {
  final int id;

  /// 안내할 지역. null이면 전체.
  final String? region;

  /// 이동 속도(`slow`, `medium`, `high`).
  final String speed;

  /// 화면 테마(`dark`, `light`).
  final String theme;
  const AppSettingsRow({
    required this.id,
    this.region,
    required this.speed,
    required this.theme,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || region != null) {
      map['region'] = Variable<String>(region);
    }
    map['speed'] = Variable<String>(speed);
    map['theme'] = Variable<String>(theme);
    return map;
  }

  AppSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsTableCompanion(
      id: Value(id),
      region: region == null && nullToAbsent
          ? const Value.absent()
          : Value(region),
      speed: Value(speed),
      theme: Value(theme),
    );
  }

  factory AppSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      region: serializer.fromJson<String?>(json['region']),
      speed: serializer.fromJson<String>(json['speed']),
      theme: serializer.fromJson<String>(json['theme']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'region': serializer.toJson<String?>(region),
      'speed': serializer.toJson<String>(speed),
      'theme': serializer.toJson<String>(theme),
    };
  }

  AppSettingsRow copyWith({
    int? id,
    Value<String?> region = const Value.absent(),
    String? speed,
    String? theme,
  }) => AppSettingsRow(
    id: id ?? this.id,
    region: region.present ? region.value : this.region,
    speed: speed ?? this.speed,
    theme: theme ?? this.theme,
  );
  AppSettingsRow copyWithCompanion(AppSettingsTableCompanion data) {
    return AppSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      region: data.region.present ? data.region.value : this.region,
      speed: data.speed.present ? data.speed.value : this.speed,
      theme: data.theme.present ? data.theme.value : this.theme,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsRow(')
          ..write('id: $id, ')
          ..write('region: $region, ')
          ..write('speed: $speed, ')
          ..write('theme: $theme')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, region, speed, theme);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingsRow &&
          other.id == this.id &&
          other.region == this.region &&
          other.speed == this.speed &&
          other.theme == this.theme);
}

class AppSettingsTableCompanion extends UpdateCompanion<AppSettingsRow> {
  final Value<int> id;
  final Value<String?> region;
  final Value<String> speed;
  final Value<String> theme;
  const AppSettingsTableCompanion({
    this.id = const Value.absent(),
    this.region = const Value.absent(),
    this.speed = const Value.absent(),
    this.theme = const Value.absent(),
  });
  AppSettingsTableCompanion.insert({
    this.id = const Value.absent(),
    this.region = const Value.absent(),
    this.speed = const Value.absent(),
    this.theme = const Value.absent(),
  });
  static Insertable<AppSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? region,
    Expression<String>? speed,
    Expression<String>? theme,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (region != null) 'region': region,
      if (speed != null) 'speed': speed,
      if (theme != null) 'theme': theme,
    });
  }

  AppSettingsTableCompanion copyWith({
    Value<int>? id,
    Value<String?>? region,
    Value<String>? speed,
    Value<String>? theme,
  }) {
    return AppSettingsTableCompanion(
      id: id ?? this.id,
      region: region ?? this.region,
      speed: speed ?? this.speed,
      theme: theme ?? this.theme,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (region.present) {
      map['region'] = Variable<String>(region.value);
    }
    if (speed.present) {
      map['speed'] = Variable<String>(speed.value);
    }
    if (theme.present) {
      map['theme'] = Variable<String>(theme.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('region: $region, ')
          ..write('speed: $speed, ')
          ..write('theme: $theme')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SpeechSettingsTableTable speechSettingsTable =
      $SpeechSettingsTableTable(this);
  late final $AppSettingsTableTable appSettingsTable = $AppSettingsTableTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    speechSettingsTable,
    appSettingsTable,
  ];
}

typedef $$SpeechSettingsTableTableCreateCompanionBuilder =
    SpeechSettingsTableCompanion Function({
      Value<int> id,
      required String gender,
      required double speed,
      required int pitch,
      required int volume,
      Value<int> commandWaitMs,
    });
typedef $$SpeechSettingsTableTableUpdateCompanionBuilder =
    SpeechSettingsTableCompanion Function({
      Value<int> id,
      Value<String> gender,
      Value<double> speed,
      Value<int> pitch,
      Value<int> volume,
      Value<int> commandWaitMs,
    });

class $$SpeechSettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SpeechSettingsTableTable> {
  $$SpeechSettingsTableTableFilterComposer({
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

  ColumnFilters<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pitch => $composableBuilder(
    column: $table.pitch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get volume => $composableBuilder(
    column: $table.volume,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get commandWaitMs => $composableBuilder(
    column: $table.commandWaitMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SpeechSettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SpeechSettingsTableTable> {
  $$SpeechSettingsTableTableOrderingComposer({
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

  ColumnOrderings<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pitch => $composableBuilder(
    column: $table.pitch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get volume => $composableBuilder(
    column: $table.volume,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get commandWaitMs => $composableBuilder(
    column: $table.commandWaitMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpeechSettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpeechSettingsTableTable> {
  $$SpeechSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get gender =>
      $composableBuilder(column: $table.gender, builder: (column) => column);

  GeneratedColumn<double> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  GeneratedColumn<int> get pitch =>
      $composableBuilder(column: $table.pitch, builder: (column) => column);

  GeneratedColumn<int> get volume =>
      $composableBuilder(column: $table.volume, builder: (column) => column);

  GeneratedColumn<int> get commandWaitMs => $composableBuilder(
    column: $table.commandWaitMs,
    builder: (column) => column,
  );
}

class $$SpeechSettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpeechSettingsTableTable,
          SpeechSettingsRow,
          $$SpeechSettingsTableTableFilterComposer,
          $$SpeechSettingsTableTableOrderingComposer,
          $$SpeechSettingsTableTableAnnotationComposer,
          $$SpeechSettingsTableTableCreateCompanionBuilder,
          $$SpeechSettingsTableTableUpdateCompanionBuilder,
          (
            SpeechSettingsRow,
            BaseReferences<
              _$AppDatabase,
              $SpeechSettingsTableTable,
              SpeechSettingsRow
            >,
          ),
          SpeechSettingsRow,
          PrefetchHooks Function()
        > {
  $$SpeechSettingsTableTableTableManager(
    _$AppDatabase db,
    $SpeechSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpeechSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpeechSettingsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SpeechSettingsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> gender = const Value.absent(),
                Value<double> speed = const Value.absent(),
                Value<int> pitch = const Value.absent(),
                Value<int> volume = const Value.absent(),
                Value<int> commandWaitMs = const Value.absent(),
              }) => SpeechSettingsTableCompanion(
                id: id,
                gender: gender,
                speed: speed,
                pitch: pitch,
                volume: volume,
                commandWaitMs: commandWaitMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String gender,
                required double speed,
                required int pitch,
                required int volume,
                Value<int> commandWaitMs = const Value.absent(),
              }) => SpeechSettingsTableCompanion.insert(
                id: id,
                gender: gender,
                speed: speed,
                pitch: pitch,
                volume: volume,
                commandWaitMs: commandWaitMs,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SpeechSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpeechSettingsTableTable,
      SpeechSettingsRow,
      $$SpeechSettingsTableTableFilterComposer,
      $$SpeechSettingsTableTableOrderingComposer,
      $$SpeechSettingsTableTableAnnotationComposer,
      $$SpeechSettingsTableTableCreateCompanionBuilder,
      $$SpeechSettingsTableTableUpdateCompanionBuilder,
      (
        SpeechSettingsRow,
        BaseReferences<
          _$AppDatabase,
          $SpeechSettingsTableTable,
          SpeechSettingsRow
        >,
      ),
      SpeechSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableTableCreateCompanionBuilder =
    AppSettingsTableCompanion Function({
      Value<int> id,
      Value<String?> region,
      Value<String> speed,
      Value<String> theme,
    });
typedef $$AppSettingsTableTableUpdateCompanionBuilder =
    AppSettingsTableCompanion Function({
      Value<int> id,
      Value<String?> region,
      Value<String> speed,
      Value<String> theme,
    });

class $$AppSettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableFilterComposer({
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

  ColumnFilters<String> get region => $composableBuilder(
    column: $table.region,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get theme => $composableBuilder(
    column: $table.theme,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableOrderingComposer({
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

  ColumnOrderings<String> get region => $composableBuilder(
    column: $table.region,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get theme => $composableBuilder(
    column: $table.theme,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get region =>
      $composableBuilder(column: $table.region, builder: (column) => column);

  GeneratedColumn<String> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  GeneratedColumn<String> get theme =>
      $composableBuilder(column: $table.theme, builder: (column) => column);
}

class $$AppSettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTableTable,
          AppSettingsRow,
          $$AppSettingsTableTableFilterComposer,
          $$AppSettingsTableTableOrderingComposer,
          $$AppSettingsTableTableAnnotationComposer,
          $$AppSettingsTableTableCreateCompanionBuilder,
          $$AppSettingsTableTableUpdateCompanionBuilder,
          (
            AppSettingsRow,
            BaseReferences<
              _$AppDatabase,
              $AppSettingsTableTable,
              AppSettingsRow
            >,
          ),
          AppSettingsRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableTableManager(
    _$AppDatabase db,
    $AppSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> region = const Value.absent(),
                Value<String> speed = const Value.absent(),
                Value<String> theme = const Value.absent(),
              }) => AppSettingsTableCompanion(
                id: id,
                region: region,
                speed: speed,
                theme: theme,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> region = const Value.absent(),
                Value<String> speed = const Value.absent(),
                Value<String> theme = const Value.absent(),
              }) => AppSettingsTableCompanion.insert(
                id: id,
                region: region,
                speed: speed,
                theme: theme,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTableTable,
      AppSettingsRow,
      $$AppSettingsTableTableFilterComposer,
      $$AppSettingsTableTableOrderingComposer,
      $$AppSettingsTableTableAnnotationComposer,
      $$AppSettingsTableTableCreateCompanionBuilder,
      $$AppSettingsTableTableUpdateCompanionBuilder,
      (
        AppSettingsRow,
        BaseReferences<_$AppDatabase, $AppSettingsTableTable, AppSettingsRow>,
      ),
      AppSettingsRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SpeechSettingsTableTableTableManager get speechSettingsTable =>
      $$SpeechSettingsTableTableTableManager(_db, _db.speechSettingsTable);
  $$AppSettingsTableTableTableManager get appSettingsTable =>
      $$AppSettingsTableTableTableManager(_db, _db.appSettingsTable);
}
