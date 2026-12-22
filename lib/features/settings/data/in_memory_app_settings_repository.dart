import '../domain/app_settings.dart';
import '../domain/app_settings_repository.dart';

/// 메모리에만 두는 앱 설정 저장소. 테스트와 DB가 없는 환경에서 쓴다.
class InMemoryAppSettingsRepository implements AppSettingsRepository {
  InMemoryAppSettingsRepository([this._settings = const AppSettings()]);

  AppSettings _settings;

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async => _settings = settings;
}
