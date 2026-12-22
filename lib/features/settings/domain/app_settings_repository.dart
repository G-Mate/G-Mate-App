import 'app_settings.dart';

/// 앱 설정(지역, 이동 속도, 화면 테마) 저장소. 저장한 적이 없으면 기본값이다.
abstract interface class AppSettingsRepository {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}
