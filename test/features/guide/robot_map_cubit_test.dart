import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_map.dart';
import 'package:g_mate/features/guide/presentation/bloc/robot_map_cubit.dart';

/// 지도와 위치를 정해 둔 값으로 돌려주는 로봇.
class _MapRobot extends FakeRobotController {
  _MapRobot(this.result);

  final RobotMap? result;

  @override
  Future<RobotMap?> getMap() async => result;
}

void main() {
  final map = RobotMap(
    png: Uint8List(0),
    width: 10,
    height: 10,
    resolution: 0.05,
    originX: 0,
    originY: 0,
    cropLeft: 0,
    topRow: 9,
  );

  test('지도를 불러오고, 위치 이벤트를 따라간다', () async {
    final robot = _MapRobot(map);
    final cubit = RobotMapCubit(robot);

    await cubit.load();

    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.map, map);
    expect(cubit.state.position, isNull);

    robot.emitPosition(1.5, 2, 0.5);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.position, const RobotPosition(x: 1.5, y: 2, yaw: 0.5));
    await cubit.close();
    await robot.dispose();
  });

  test('지도를 읽지 못해도 오류 없이 지도가 null로 남는다', () async {
    final cubit = RobotMapCubit(_MapRobot(null));

    await cubit.load();

    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.map, isNull);
    await cubit.close();
  });
}
