import 'dart:io';

import 'package:drift/drift.dart'
    show
        OpeningDetails,
        QueryExecutor,
        QueryExecutorUser,
        Value,
        driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/database/app_database.dart';
import 'package:g_mate/core/robot/robot_speed.dart';
import 'package:g_mate/features/settings/data/drift_app_settings_repository.dart';
import 'package:g_mate/features/settings/domain/app_settings.dart';
import 'package:g_mate/features/speech/data/drift_speech_settings_repository.dart';
import 'package:g_mate/features/speech/domain/speech_settings.dart';

void main() {
  // 파일 DB 테스트는 메모리 DB와 따로 열고 닫으므로 여러 번 연다는 경고를 끈다.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  test('음성 설정은 저장 전에는 기본값이다', () async {
    expect(
      await DriftSpeechSettingsRepository(db).load(),
      const SpeechSettings(),
    );
  });

  test('음성 설정을 저장하고 다시 읽는다', () async {
    final repo = DriftSpeechSettingsRepository(db);
    const settings = SpeechSettings(
      gender: VoiceGender.male,
      speed: 1.5,
      pitch: -3,
      volume: 8,
    );
    await repo.save(settings);
    await repo.save(settings);
    expect(await repo.load(), settings);
  });

  test('파일 DB를 닫았다 다시 열어도 저장한 음성 설정이 남는다', () async {
    final dir = await Directory.systemTemp.createTemp('g_mate_db');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/g_mate.sqlite');
    const settings = SpeechSettings(speed: 1.5, volume: 8);

    final first = AppDatabase(NativeDatabase(file));
    await DriftSpeechSettingsRepository(first).save(settings);
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    final loaded = await DriftSpeechSettingsRepository(second).load();
    await second.close();

    expect(loaded, settings);
  });

  test('스키마 1 DB를 열면 명령 기다리는 시간 칸을 더하고 학교 소개·장소·투어 표는 지운다', () async {
    final dir = await Directory.systemTemp.createTemp('g_mate_db_v1');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/g_mate.sqlite');
    // 스키마 1의 음성 설정 표를 직접 만든다.
    final v1 = NativeDatabase(
      file,
      setup: (raw) {
        raw.execute(
          'CREATE TABLE speech_settings (id INTEGER NOT NULL PRIMARY KEY, '
          'gender TEXT NOT NULL, speed REAL NOT NULL, pitch INTEGER NOT NULL, '
          'volume INTEGER NOT NULL)',
        );
        raw.execute(
          "INSERT INTO speech_settings VALUES (0, 'male', 1.5, 2, 8)",
        );
        // 스키마 2까지의 학교 소개 표 (숫자 stats 열이 있었다).
        raw.execute(
          'CREATE TABLE school_infos (id INTEGER NOT NULL PRIMARY KEY, '
          'name TEXT NOT NULL, intro TEXT NOT NULL, stats TEXT NOT NULL, '
          'floor_labels TEXT NOT NULL, image_path TEXT)',
        );
        raw.execute(
          "INSERT INTO school_infos VALUES (0, '옛 학교', '옛 소개', "
          "'[{\"value\":\"2015\",\"label\":\"개교\"}]', '{\"1\":\"행정\"}', NULL)",
        );
        // 스키마 3까지의 장소 표 (층 floor 열이 있었다).
        raw.execute(
          'CREATE TABLE places (key TEXT NOT NULL PRIMARY KEY, '
          'name TEXT NOT NULL, floor INTEGER NOT NULL, '
          'category TEXT NOT NULL, keywords TEXT NOT NULL, '
          'speech TEXT NOT NULL, original_speech TEXT NOT NULL, '
          'line_interval_ms INTEGER NOT NULL, image_path TEXT)',
        );
        raw.execute(
          "INSERT INTO places VALUES ('old_room', '옛 교실', 3, 'office', "
          "'[\"옛\"]', '{}', '{}', 5000, NULL)",
        );
        raw.execute(
          'CREATE TABLE tours (key TEXT NOT NULL PRIMARY KEY, '
          'name TEXT NOT NULL, description TEXT NOT NULL, '
          'duration_minutes INTEGER NOT NULL, stops TEXT NOT NULL, '
          'image_path TEXT)',
        );
        raw.execute('PRAGMA user_version = 1');
      },
    );
    await v1.ensureOpen(_NoUser());
    await v1.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final settings = await DriftSpeechSettingsRepository(upgraded).load();
    // 학교 소개는 앱에 고정한 페이지로, 장소와 투어는 센터 시퀀스로 바뀌어 표를 지운다.
    final tables = await upgraded
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((row) => row.read<String>('name'))
        .get();
    await upgraded.close();

    expect(
      tables,
      isNot(
        anyOf(contains('school_infos'), contains('places'), contains('tours')),
      ),
    );

    expect(settings.gender, VoiceGender.male);
    expect(settings.volume, 8);
    expect(settings.commandWait, SpeechSettings.defaultCommandWait);
  });

  test('앱 설정은 저장 전에는 기본값이고, 저장하면 다시 읽는다', () async {
    final repo = DriftAppSettingsRepository(db);
    expect(await repo.load(), const AppSettings());

    const settings = AppSettings(
      region: '1층 내부',
      speed: 12,
      theme: ThemeChoice.light,
    );
    await repo.save(settings);
    expect(await repo.load(), settings);

    // 전체(null)로 되돌려도 저장된다.
    await repo.save(settings.copyWith(clearRegion: true));
    expect((await repo.load()).region, isNull);
  });

  test('예전에 이름으로 저장한 이동 속도는 숫자로 옮겨 읽고, 이상한 값은 처음 값으로 읽는다', () async {
    final repo = DriftAppSettingsRepository(db);
    Future<int> speedOf(String stored) async {
      await db
          .into(db.appSettingsTable)
          .insertOnConflictUpdate(
            AppSettingsTableCompanion(
              id: const Value(AppDatabase.singleRowId),
              speed: Value(stored),
            ),
          );
      return (await repo.load()).speed;
    }

    expect(await speedOf('slow'), 4);
    expect(await speedOf('medium'), 7);
    expect(await speedOf('high'), 10);
    expect(await speedOf('9'), 9);
    expect(await speedOf('99'), GoToSpeed.max);
    expect(await speedOf('0'), GoToSpeed.min);
    expect(await speedOf('빠름'), GoToSpeed.initial);
  });

  test('명령 기다리는 시간을 저장하고 다시 읽는다', () async {
    final repo = DriftSpeechSettingsRepository(db);
    await repo.save(const SpeechSettings(commandWait: Duration(seconds: 7)));
    expect((await repo.load()).commandWait, const Duration(seconds: 7));
  });
}

/// 스키마 1 파일을 만들 때만 쓰는 빈 사용자.
class _NoUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
