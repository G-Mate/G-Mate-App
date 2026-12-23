import 'package:equatable/equatable.dart';

import '../../../core/robot/robot_speed.dart';

/// 숫자 설정의 기본값과 범위.
class NumRange<T extends num> extends Equatable {
  const NumRange({
    required this.defaultValue,
    required this.min,
    required this.max,
  });

  final T defaultValue;
  final T min;
  final T max;

  @override
  List<Object?> get props => [defaultValue, min, max];
}

/// 설정 기본값과 선택 범위(app-defaults.yaml).
class AppDefaults extends Equatable {
  const AppDefaults({
    required this.region,
    required this.robotSpeed,
    required this.theme,
    required this.voiceGender,
    required this.voiceSpeed,
    required this.voicePitch,
    required this.voiceVolume,
    required this.commandWaitSeconds,
    required this.idleHome,
    required this.adminHold,
  });

  /// 처음 보여 줄 지역. null이면 전체.
  final String? region;
  final RobotSpeed robotSpeed;

  /// `dark` 또는 `light`.
  final String theme;

  /// `female` 또는 `male`.
  final String voiceGender;
  final NumRange<double> voiceSpeed;
  final NumRange<int> voicePitch;
  final NumRange<int> voiceVolume;
  final NumRange<int> commandWaitSeconds;

  /// 조작이 없으면 홈으로 돌아가는 시간.
  final Duration idleHome;

  /// 관리 모드로 들어가려고 길게 누르는 시간.
  final Duration adminHold;

  @override
  List<Object?> get props => [
    region,
    robotSpeed,
    theme,
    voiceGender,
    voiceSpeed,
    voicePitch,
    voiceVolume,
    commandWaitSeconds,
    idleHome,
    adminHold,
  ];
}
