import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/robot/robot_controller.dart';

/// 관리 모드 메인. 앱을 닫고 temi 홈으로 나가는 동작을 맡는다.
class AdminHomeCubit extends Cubit<void> {
  AdminHomeCubit(this._robot) : super(null);

  final RobotController _robot;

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
