import 'app_rules.dart';
import 'rules_files.dart';
import 'rules_status.dart';

/// 규칙(음성 명령, 태그 규칙, 설정 기본값)을 가져오는 곳. 파일마다 따로 받고 따로 저장한다.
///
/// 순서: 켜질 때 원격(규칙 저장소)에서 받아 구조를 검사한 뒤 저장한다. 못 받거나 깨졌으면
/// 지난번에 저장한 것을 쓰고, 그것도 없으면 앱에 넣은 기본 사본을 쓴다.
/// 한 파일만 새로 받으면 나머지 파일과 맞지 않을 수 있어서, 새 파일을 지금 쓰는 나머지
/// 파일과 합쳐서 검사하고 통과할 때만 저장한다.
abstract interface class RulesRepository {
  /// 저장해 둔 규칙, 없거나 깨졌으면 앱 기본 사본. 네트워크를 쓰지 않아 바로 끝난다.
  Future<AppRules> loadLocal();

  /// 앱을 켤 때 세 파일을 모두 받아 저장한다. 하나라도 받아 저장했으면 그 뒤에 쓸
  /// 규칙을, 모두 못 받았으면 null을 돌려준다. 예외를 던지지 않는다.
  Future<AppRules?> refresh();

  /// 파일마다의 출처, 받은 시각, 마지막으로 한 일과 받는 주소.
  Future<RulesSnapshot> snapshot();

  /// 지금 쓰는 [kind] 파일의 원문.
  Future<String> textOf(RulesFileKind kind);

  /// [kind] 파일 하나만 받는다. 예외를 던지지 않고 결과로 알린다.
  Future<RulesOperation> refreshFile(RulesFileKind kind);

  /// 세 파일을 모두 받는다. 일부만 실패할 수 있어서 파일마다 결과를 돌려준다.
  Future<RulesOperation> refreshAll();
}
