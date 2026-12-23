import 'package:drift_flutter/drift_flutter.dart';
import 'package:get_it/get_it.dart';

import '../core/database/app_database.dart';
import '../core/robot/fake_robot_controller.dart';
import '../core/robot/robot_controller.dart';
import '../core/robot/temi_robot_controller.dart';
import '../features/admin/data/secure_admin_pin_repository.dart';
import '../features/admin/domain/admin_pin_repository.dart';
import '../features/place/data/robot_floor_repository.dart';
import '../features/place/data/sequence_place_repository.dart';
import '../features/place/domain/floor_repository.dart';
import '../features/place/domain/place_repository.dart';
import '../features/rules/data/cached_rules_repository.dart';
import '../features/rules/data/rules_sources.dart';
import '../features/rules/domain/rules_repository.dart';
import '../features/settings/data/drift_app_settings_repository.dart';
import '../features/settings/domain/app_settings_repository.dart';
import '../features/speech/data/drift_speech_settings_repository.dart';
import '../features/speech/domain/speech_settings_repository.dart';
import '../features/tour/data/sequence_tour_repository.dart';
import '../features/tour/domain/tour_repository.dart';

final getIt = GetIt.instance;

/// `--dart-define=USE_FAKE_ROBOT=false`로 빌드하면 실기 브리지를 쓴다.
/// 로봇 지도가 준비되기 전까지는 Fake가 기본값이다.
const useFakeRobot = bool.fromEnvironment('USE_FAKE_ROBOT', defaultValue: true);

/// 앱 문서 폴더에 만드는 SQLite 파일 이름.
const _databaseName = 'g_mate';

void configureDependencies() {
  getIt
    ..registerLazySingleton<RobotController>(
      () => useFakeRobot ? FakeRobotController() : TemiRobotController(),
      dispose: (robot) => robot.dispose(),
    )
    ..registerLazySingleton<AppDatabase>(
      () => AppDatabase(driftDatabase(name: _databaseName)),
      dispose: (db) => db.close(),
    )
    ..registerLazySingleton<RulesRepository>(
      () => CachedRulesRepository(
        remote: HttpRulesRemote(),
        store: FileRulesStore(),
        assets: BundleRulesAssets(),
      ),
    )
    ..registerLazySingleton<PlaceRepository>(
      () => SequencePlaceRepository(getIt()),
    )
    ..registerLazySingleton<FloorRepository>(
      () => RobotFloorRepository(getIt()),
    )
    ..registerLazySingleton<SpeechSettingsRepository>(
      () => DriftSpeechSettingsRepository(getIt()),
    )
    ..registerLazySingleton<AppSettingsRepository>(
      () => DriftAppSettingsRepository(getIt()),
    )
    ..registerLazySingleton<AdminPinRepository>(SecureAdminPinRepository.new)
    ..registerLazySingleton<TourRepository>(
      () => SequenceTourRepository(getIt()),
    );
}
