import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/features/admin/presentation/bloc/admin_home_cubit.dart';

void main() {
  test('앱 종료는 로봇에 키오스크 해제와 종료를 맡긴다', () async {
    final robot = FakeRobotController();
    final cubit = AdminHomeCubit(robot);

    await cubit.exitApp();

    expect(robot.exitCount, 1);
    expect(robot.exitResetHomeCount, 0);
    await cubit.exitApp(resetHome: true);
    expect(robot.exitCount, 2);
    expect(robot.exitResetHomeCount, 1);
    await cubit.close();
    await robot.dispose();
  });
}
