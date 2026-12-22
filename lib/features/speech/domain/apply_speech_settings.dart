import '../../../core/robot/robot_controller.dart';
import 'speech_settings.dart';

/// [settings]의 목소리(성별·속도·높낮이)와 음량을 temi에 넘긴다.
///
/// 로봇이 준비되지 않았거나, SETTINGS 권한이 없거나, temi 버전이 목소리 설정을
/// 지원하지 않아도 앱은 멈추지 않는다. 적용했으면 true, 못 했으면 false.
Future<bool> applySpeechSettings(
  RobotController robot,
  SpeechSettings settings,
) async {
  try {
    await robot.setTtsVoice(
      male: settings.gender == VoiceGender.male,
      speed: settings.speed,
      pitch: settings.pitch,
      volume: settings.volume,
    );
    return true;
  } on Object {
    return false;
  }
}
