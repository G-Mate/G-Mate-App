import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/robot/robot_controller.dart';
import '../../../rules/domain/rules_repository.dart';
import '../../../rules/domain/rules_status.dart';

/// 관리 모드 메인. 앱을 닫고 temi 홈으로 나가는 동작과, 설정 목록의 [규칙 파일] 줄에
/// 보일 지금 규칙의 출처를 맡는다. 상태는 규칙의 출처(불러오기 전에는 null)다.
class AdminHomeCubit extends Cubit<RulesSource?> {
  AdminHomeCubit(this._robot, this._rules) : super(null);

  final RobotController _robot;
  final RulesRepository _rules;

  /// 지금 쓰는 규칙의 출처를 읽는다. 규칙 파일 화면에서 돌아올 때도 다시 부른다.
  Future<void> loadRulesSource() async {
    final status = await _rules.status();
    if (!isClosed) emit(status.source);
  }

  /// temi 지도·층·위치 정보를 글로 읽는다. 읽지 못하면 이유를 글로 돌려준다.
  Future<String> describeMaps() async {
    try {
      final text = await _robot.describeMaps();
      final zones = await _robot.getZoneMap();
      final all = [if (text.isNotEmpty) text, '[zone]\n${zones.describe()}'];
      return all.join('\n\n');
    } on Object catch (e) {
      return '읽지 못했습니다: $e';
    }
  }

  /// 키오스크를 풀고 앱을 닫는다. [resetHome]이면 temi 홈 화면 지정도 기본으로 되돌린다.
  Future<void> exitApp({bool resetHome = false}) =>
      _robot.exitApp(resetHome: resetHome);
}
