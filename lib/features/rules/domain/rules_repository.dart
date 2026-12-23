import 'app_rules.dart';
import 'rules_status.dart';

/// 규칙(음성 명령, 태그 규칙, 설정 기본값)을 가져오는 곳.
///
/// 순서: 켜질 때 원격(규칙 저장소)에서 받아 구조를 검사한 뒤 저장한다. 못 받거나 깨졌으면
/// 지난번에 저장한 것을 쓰고, 그것도 없으면 앱에 넣은 기본 사본을 쓴다.
abstract interface class RulesRepository {
  /// 저장해 둔 규칙, 없거나 깨졌으면 앱에 넣은 기본 사본. 네트워크를 쓰지 않아 바로 끝난다.
  Future<AppRules> loadLocal();

  /// 원격에서 받아 구조를 검사하고 저장한 규칙. 못 받았거나 규칙이 깨졌으면 null이고,
  /// 이미 저장된 규칙은 그대로 둔다. 예외를 던지지 않는다.
  Future<AppRules?> refresh();

  /// [refresh]와 같지만 실패한 이유를 알려 준다. 관리 모드에서 직접 받아 볼 때 쓴다.
  Future<RulesRefreshResult> refreshNow();

  /// 지금 쓰는 규칙의 출처, 마지막으로 받은 시각, 받는 주소.
  Future<RulesStatus> status();

  /// 저장해 둔 규칙을 지우고 앱 기본 사본의 규칙을 돌려준다.
  Future<AppRules> resetToAssets();
}
