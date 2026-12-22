import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// 음성 설정. 한 줄만 둔다 (id = [AppDatabase.singleRowId]).
@DataClassName('SpeechSettingsRow')
class SpeechSettingsTable extends Table {
  @override
  String get tableName => 'speech_settings';

  IntColumn get id => integer()();
  TextColumn get gender => text()();
  RealColumn get speed => real()();
  IntColumn get pitch => integer()();
  IntColumn get volume => integer()();

  /// 음성 명령을 안내하기 전에 기다리는 시간 (밀리초). 스키마 2에서 추가.
  IntColumn get commandWaitMs =>
      integer().withDefault(const Constant(defaultCommandWaitMs))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 앱 설정. 한 줄만 둔다 (id = [AppDatabase.singleRowId]). 스키마 6에서 추가.
@DataClassName('AppSettingsRow')
class AppSettingsTable extends Table {
  @override
  String get tableName => 'app_settings';

  IntColumn get id => integer()();

  /// 안내할 지역. null이면 전체.
  TextColumn get region => text().nullable()();

  /// 이동 속도(`slow`, `medium`, `high`).
  TextColumn get speed => text().withDefault(const Constant('medium'))();

  /// 화면 테마(`dark`, `light`).
  TextColumn get theme => text().withDefault(const Constant('dark'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// 음성 명령 기다리는 시간 기본값 (밀리초). `SpeechSettings.defaultCommandWait`와 같다.
const defaultCommandWaitMs = 3000;

/// 앱 로컬 DB(drift). 표 정의만 두고, 도메인 값으로 바꾸는 일은 기능별
/// `data/` 저장소가 맡는다.
@DriftDatabase(tables: [SpeechSettingsTable, AppSettingsTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// 한 줄만 두는 표(음성 설정, 앱 설정)의 id.
  static const singleRowId = 0;

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(
          speechSettingsTable,
          speechSettingsTable.commandWaitMs,
        );
      }
      if (from < 3) {
        // 학교 개요는 앱에 고정한 소개 페이지로 바꿔서 학교 소개 표를 지운다.
        await m.deleteTable('school_infos');
      }
      if (from < 5) {
        // 장소와 투어는 temi 센터의 시퀀스로 옮겨서 앱에 저장하지 않는다.
        await m.deleteTable('places');
        await m.deleteTable('tours');
      }
      if (from < 6) {
        await m.createTable(appSettingsTable);
      }
    },
  );
}
