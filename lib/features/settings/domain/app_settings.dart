import 'package:equatable/equatable.dart';

import '../../../core/robot/robot_speed.dart';
import '../../rules/domain/app_rules.dart';

/// 화면 테마.
enum ThemeChoice {
  dark('어둡게'),
  light('밝게');

  const ThemeChoice(this.label);

  final String label;
}

/// temi 기기마다 저장하는 앱 설정: 안내할 지역, 이동 속도, 화면 테마.
class AppSettings extends Equatable {
  const AppSettings({
    this.region,
    this.speed = GoToSpeed.initial,
    this.theme = ThemeChoice.dark,
  });

  /// 규칙 저장소 app-defaults.yaml(`defaults`)의 기본값으로 만든 설정.
  /// 저장한 설정이 없을 때 쓴다.
  factory AppSettings.initial() {
    final d = AppRules.current.defaults;
    return AppSettings(
      region: d.region,
      // 규칙 파일은 느리게·보통·빠르게 이름으로 기본값을 정하고, 앱은 그 값을 0.1 m/s 정수로 쓴다.
      speed: d.robotSpeed.tenths,
      theme: d.theme == 'light' ? ThemeChoice.light : ThemeChoice.dark,
    );
  }

  /// 안내할 지역(예: `1층 내부`). null이면 전체(모든 지역의 장소와 투어).
  final String? region;

  /// temi가 안내할 때 움직이는 빠르기. 0.1 m/s 단위 정수(7 = 0.7 m/s).
  final int speed;

  final ThemeChoice theme;

  /// 설정 화면에 보이는 지역 글. 고른 지역이 없으면 '전체'.
  String get regionLabel => region ?? '전체';

  AppSettings copyWith({
    String? region,
    bool clearRegion = false,
    int? speed,
    ThemeChoice? theme,
  }) => AppSettings(
    region: clearRegion ? null : (region ?? this.region),
    speed: speed ?? this.speed,
    theme: theme ?? this.theme,
  );

  @override
  List<Object?> get props => [region, speed, theme];
}
