import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/robot/robot_controller.dart';

/// 관리 모드 메인. 앱을 닫고 temi 홈으로 나가는 동작을 맡는다.
class AdminHomeCubit extends Cubit<void> {
  AdminHomeCubit(this._robot) : super(null);

  final RobotController _robot;

  /// 키오스크를 풀고 앱을 닫는다. [resetHome]이면 temi 홈 화면 지정도 기본으로 되돌린다.
  Future<void> exitApp({bool resetHome = false}) =>
      _robot.exitApp(resetHome: resetHome);
}
