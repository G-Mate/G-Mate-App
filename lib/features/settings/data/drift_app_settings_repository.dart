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
      speed: RobotSpeed.values.asNameMap()[row.speed] ?? RobotSpeed.medium,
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
          speed: Value(settings.speed.name),
          theme: Value(settings.theme.name),
        ),
      );
}
