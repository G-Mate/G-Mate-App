import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/robot/robot_controller.dart';
import '../../../../core/robot/robot_event.dart';
import '../../../../core/robot/robot_map.dart';

/// 이동 중 화면의 지도: temi 내장 지도를 불러오고 로봇의 현재 위치를 따라간다.
///
/// 지도를 읽지 못해도(오프라인, 지도 없음 등) 오류 없이 [RobotMapState.map]이 null로 남는다.
class RobotMapCubit extends Cubit<RobotMapState> {
  RobotMapCubit(this._robot) : super(const RobotMapState());

  final RobotController _robot;
  StreamSubscription<RobotEvent>? _subscription;

  Future<void> load() async {
    _subscription ??= _robot.events.listen((event) {
      if (event is PositionChanged && !isClosed) {
        emit(
          state.copyWith(
            position: RobotPosition(x: event.x, y: event.y, yaw: event.yaw),
          ),
        );
      }
    });
    RobotMap? map;
    try {
      map = await _robot.getMap();
    } on Object {
      map = null;
    }
    if (!isClosed) emit(state.copyWith(isLoading: false, map: map));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

/// 지도 위 로봇의 위치. [x], [y]는 미터, [yaw]는 라디안이다.
class RobotPosition extends Equatable {
  const RobotPosition({required this.x, required this.y, required this.yaw});

  final double x;
  final double y;
  final double yaw;

  @override
  List<Object?> get props => [x, y, yaw];
}

class RobotMapState extends Equatable {
  const RobotMapState({this.isLoading = true, this.map, this.position});

  final bool isLoading;

  /// 불러온 지도. 다 불러왔는데 null이면 지도를 읽지 못한 것이다.
  final RobotMap? map;

  /// 로봇의 현재 위치. 아직 받지 못했으면 null.
  final RobotPosition? position;

  RobotMapState copyWith({
    bool? isLoading,
    RobotMap? map,
    RobotPosition? position,
  }) => RobotMapState(
    isLoading: isLoading ?? this.isLoading,
    map: map ?? this.map,
    position: position ?? this.position,
  );

  @override
  List<Object?> get props => [isLoading, map, position];
}
