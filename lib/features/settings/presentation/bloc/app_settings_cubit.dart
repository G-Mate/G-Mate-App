import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/robot/robot_controller.dart';
import '../../../../core/robot/robot_event.dart';
import '../../../../core/robot/robot_speed.dart';
import '../../../place/domain/floor_repository.dart';
import '../../../place/domain/region.dart';
import '../../../speech/domain/apply_speech_settings.dart';
import '../../../speech/domain/speech_settings_repository.dart';
import '../../domain/app_settings.dart';
import '../../domain/app_settings_repository.dart';

/// 앱 전체 설정(지역, 이동 속도, 화면 테마). 앱이 켜질 때 불러오고, 바꾸면 저장한다.
///
/// 이동 속도, 목소리·음량, 고른 지역의 층 지도는 로봇이 준비되면 temi에 적용한다.
/// 적용하지 못해도(권한, temi 버전) 앱은 멈추지 않는다.
class AppSettingsCubit extends Cubit<AppSettings> {
  AppSettingsCubit({
    required RobotController robot,
    required AppSettingsRepository settings,
    required SpeechSettingsRepository speech,
    required FloorRepository floors,
  }) : _robot = robot,
       _settings = settings,
       _speech = speech,
       _floors = floors,
       super(AppSettings.initial());

  final RobotController _robot;
  final AppSettingsRepository _settings;
  final SpeechSettingsRepository _speech;
  final FloorRepository _floors;
  StreamSubscription<RobotEvent>? _subscription;

  Future<void> load() async {
    emit(await _settings.load());
    _subscription = _robot.events.listen((event) {
      if (event is RobotReadyChanged && event.isReady) {
        unawaited(_applyToRobot());
      }
    });
    if (await _robot.isReady()) await _applyToRobot();
  }

  Future<void> selectTheme(ThemeChoice theme) =>
      _change(state.copyWith(theme: theme));

  /// 이동 속도를 [tenths](0.1 m/s 단위)로 정한다. 범위를 벗어나면 끝 값으로 맞춘다.
  Future<void> selectSpeed(int tenths) async {
    final speed = GoToSpeed.clamp(tenths);
    if (speed == state.speed) return;
    await _change(state.copyWith(speed: speed));
    await _applySpeed();
  }

  /// [region] 지역을 고른다. null이면 전체. 그 지역의 층 지도가 있으면 불러온다.
  Future<void> selectRegion(String? region) async {
    if (region == state.region) return;
    await _change(
      region == null
          ? state.copyWith(clearRegion: true)
          : state.copyWith(region: region),
    );
    await _loadRegionMap();
  }

  Future<void> _change(AppSettings next) async {
    emit(next);
    await _settings.save(next);
  }

  Future<void> _applyToRobot() async {
    await _applySpeed();
    await applySpeechSettings(_robot, await _speech.load());
    await _loadRegionMap();
  }

  Future<void> _applySpeed() async {
    try {
      await _robot.setGoToSpeed(state.speed);
    } on Object {
      // 권한이 없으면 허용한 뒤 temi가 받아 둔 값을 적용한다.
    }
  }

  /// 고른 지역이 층(`1층 내부`)으로 시작하고 그 층의 지도가 센터에 있으면 불러온다.
  /// 이미 불러온 지도이면 저장소가 다시 부르지 않는다.
  Future<void> _loadRegionMap() async {
    final region = state.region;
    final label = region == null ? null : Regions.floorOf(region);
    if (label == null) return;
    try {
      for (final floor in await _floors.getFloors()) {
        if (floor.label == label) {
          await _floors.selectFloor(floor);
          return;
        }
      }
    } on Object {
      // 지도를 바꾸지 못해도 장소 목록은 지역으로 보여 준다.
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
