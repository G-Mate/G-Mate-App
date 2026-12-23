import 'package:equatable/equatable.dart';

import '../../rules/domain/app_defaults.dart';
import '../../rules/domain/app_rules.dart';

enum VoiceGender {
  female('여성'),
  male('남성');

  const VoiceGender(this.label);

  final String label;
}

/// 로봇이 멘트를 읽는 목소리 설정.
///
/// temi SDK가 성별·속도·높낮이를 지원하는지는 실기에서 확인한다.
class SpeechSettings extends Equatable {
  const SpeechSettings({
    this.gender = VoiceGender.female,
    this.speed = 1.0,
    this.pitch = 0,
    this.volume = 6,
    this.commandWait = defaultCommandWait,
  });

  /// 규칙 저장소 app-defaults.yaml(`defaults.voice`)의 기본값으로 만든 설정.
  /// 저장한 설정이 없을 때 쓴다.
  factory SpeechSettings.initial() {
    final d = AppRules.current.defaults;
    return SpeechSettings(
      gender: d.voiceGender == 'male' ? VoiceGender.male : VoiceGender.female,
      speed: d.voiceSpeed.defaultValue,
      pitch: d.voicePitch.defaultValue,
      volume: d.voiceVolume.defaultValue,
      commandWait: Duration(seconds: d.commandWaitSeconds.defaultValue),
    );
  }

  /// 선택 범위. 값은 app-defaults.yaml에서 읽는다.
  static AppDefaults get _defaults => AppRules.current.defaults;
  static double get minSpeed => _defaults.voiceSpeed.min;
  static double get maxSpeed => _defaults.voiceSpeed.max;
  static int get minPitch => _defaults.voicePitch.min;
  static int get maxPitch => _defaults.voicePitch.max;
  static int get minVolume => _defaults.voiceVolume.min;
  static int get maxVolume => _defaults.voiceVolume.max;

  /// 화면 글을 읽은 뒤 방문객이 누르지 않으면 할 수 있는 말을 안내하기까지
  /// 기다리는 시간의 내장 기본값. 앱이 쓰는 값은 [SpeechSettings.initial]이 읽는
  /// app-defaults.yaml 값이고, 이 값과 같은지 테스트로 확인한다.
  static const defaultCommandWait = Duration(seconds: 3);
  static Duration get minCommandWait =>
      Duration(seconds: _defaults.commandWaitSeconds.min);
  static Duration get maxCommandWait =>
      Duration(seconds: _defaults.commandWaitSeconds.max);

  final VoiceGender gender;

  /// 말하기 속도 배수 ([minSpeed]~[maxSpeed]).
  final double speed;

  /// 높낮이 ([minPitch]~[maxPitch], 0이 기본).
  final int pitch;

  /// 로봇 음량 ([minVolume]~[maxVolume]).
  final int volume;

  /// 음성 명령을 안내하기 전에 기다리는 시간 ([minCommandWait]~[maxCommandWait]).
  final Duration commandWait;

  SpeechSettings copyWith({
    VoiceGender? gender,
    double? speed,
    int? pitch,
    int? volume,
    Duration? commandWait,
  }) => SpeechSettings(
    gender: gender ?? this.gender,
    speed: speed ?? this.speed,
    pitch: pitch ?? this.pitch,
    volume: volume ?? this.volume,
    commandWait: commandWait ?? this.commandWait,
  );

  @override
  List<Object?> get props => [gender, speed, pitch, volume, commandWait];
}
