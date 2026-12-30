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

/// 음성을 듣고 거르는 기준(app-defaults.yaml의 `defaults.voice`).
/// 파일에 없으면 [VoiceListening]의 기본값으로 동작한다.
class VoiceListening extends Equatable {
  const VoiceListening({
    this.hintRepeats = 2,
    this.commandDelay = const Duration(milliseconds: 1200),
    this.speakTimeout = const Duration(seconds: 30),
    this.minPhraseLength = 3,
    this.acceptUnpromptedSpeech = true,
  });

  /// 화면 대본이 따로 정하지 않았을 때, 대답이 없으면 안내를 몇 번까지 하는지.
  final int hintRepeats;

  /// 명령을 알아들은 뒤 알아들은 말을 보여 주고 수행하기까지 기다리는 시간.
  final Duration commandDelay;

  /// 읽는 말이 끝났다는 신호가 없을 때 기다리는 최대 시간.
  final Duration speakTimeout;

  /// 이보다 짧은 명령 문구(띄어쓰기·부호를 뺀 길이)는 들린 말 전체가 그 문구일 때만 맞다.
  final int minPhraseLength;

  /// false면 앱이 묻는 중이 아닐 때(호출어로 시작한 말 등) 온 인식 결과를 무시한다.
  final bool acceptUnpromptedSpeech;

  @override
  List<Object?> get props => [
    hintRepeats,
    commandDelay,
    speakTimeout,
    minPhraseLength,
    acceptUnpromptedSpeech,
  ];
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
    this.listening = const VoiceListening(),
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

  /// 음성을 듣고 거르는 기준.
  final VoiceListening listening;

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
    listening,
  ];
}
