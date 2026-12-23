import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/robot/robot_speed.dart';
import '../domain/app_settings.dart';
import '../domain/app_settings_repository.dart';

/// 로컬 DB(drift)에 두는 앱 설정 저장소.
class DriftAppSettingsRepository implements AppSettingsRepository {
  DriftAppSettingsRepository(this._db);

  final AppDatabase _db;

  @override
  Future<AppSettings> load() async {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.id.equals(AppDatabase.singleRowId));
    final row = await query.getSingleOrNull();
    if (row == null) return AppSettings.initial();
    return AppSettings(
      region: row.region,
      speed: _parseSpeed(row.speed),
      theme: ThemeChoice.values.asNameMap()[row.theme] ?? ThemeChoice.dark,
    );
  }

  @override
  Future<void> save(AppSettings settings) => _db
      .into(_db.appSettingsTable)
      .insertOnConflictUpdate(
        AppSettingsTableCompanion(
          id: const Value(AppDatabase.singleRowId),
          region: Value(settings.region),
          speed: Value(settings.speed.toString()),
          theme: Value(settings.theme.name),
        ),
      );

  /// 저장한 글을 0.1 m/s 단위 정수로 읽는다. 예전에 이름(slow/medium/high)으로
  /// 저장한 값은 같은 빠르기의 숫자로 옮긴다.
  static int _parseSpeed(String stored) {
    final legacy = RobotSpeed.values.asNameMap()[stored];
    if (legacy != null) return legacy.tenths;
    final tenths = int.tryParse(stored);
    return tenths == null ? GoToSpeed.initial : GoToSpeed.clamp(tenths);
  }
}
