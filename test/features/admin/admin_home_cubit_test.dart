import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/features/admin/presentation/bloc/admin_home_cubit.dart';
import 'package:g_mate/features/rules/data/cached_rules_repository.dart';
import 'package:g_mate/features/rules/domain/rules_status.dart';

import '../rules/rules_fakes.dart';

CachedRulesRepository _rules() => CachedRulesRepository(
  remote: FakeRulesRemote(null),
  store: FakeRulesStore(),
  assets: FakeRulesAssets(),
);

void main() {
  test('앱 종료는 로봇에 키오스크 해제와 종료를 맡긴다', () async {
    final robot = FakeRobotController();
    final cubit = AdminHomeCubit(robot, _rules());

    await cubit.exitApp();

    expect(robot.exitCount, 1);
    expect(robot.exitResetHomeCount, 0);
    await cubit.exitApp(resetHome: true);
    expect(robot.exitCount, 2);
    expect(robot.exitResetHomeCount, 1);
    await cubit.close();
    await robot.dispose();
  });

  test('지금 규칙의 출처를 읽어 상태로 둔다', () async {
    final cubit = AdminHomeCubit(FakeRobotController(), _rules());
    expect(cubit.state, isNull);
    await cubit.loadRulesSource();
    expect(cubit.state, RulesSource.assets);
    await cubit.close();
  });
}
