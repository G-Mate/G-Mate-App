import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/robot/robot_controller.dart';
import '../../../speech/domain/apply_speech_settings.dart';
import '../../../speech/domain/speech_settings.dart';
import '../../../speech/domain/speech_settings_repository.dart';
import 'admin_tts_state.dart';

/// 음성 설정: 목소리 값을 바꾸고 미리 들은 뒤 저장한다.
class AdminTtsCubit extends Cubit<AdminTtsState> {
  AdminTtsCubit({
    required RobotController robot,
    required SpeechSettingsRepository settings,
  }) : _robot = robot,
       _settings = settings,
       super(const AdminTtsState());

  final RobotController _robot;
  final SpeechSettingsRepository _settings;

  Future<void> load() async {
    final settings = await _settings.load();
    emit(state.copyWith(isLoading: false, settings: settings));
  }

  void change(SpeechSettings settings) =>
      emit(state.copyWith(settings: settings));

  /// [기본값으로]: 화면의 값만 되돌린다. 저장은 따로 누른다.
  void reset() => emit(state.copyWith(settings: SpeechSettings.initial()));

  /// [이 설정으로 듣기]: 화면의 값을 temi에 먼저 넘기고 읽는다. 저장은 하지 않는다.
  Future<void> preview(String text) async {
    await applySpeechSettings(_robot, state.settings);
    await _robot.speak(text);
  }

  /// 저장하고 temi에도 바로 적용한다. temi에 넘기지 못해도 저장은 남는다.
  Future<void> save() async {
    await _settings.save(state.settings);
    await applySpeechSettings(_robot, state.settings);
    emit(state.copyWith(saveCount: state.saveCount + 1));
  }
}
