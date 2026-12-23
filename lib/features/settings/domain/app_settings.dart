import 'package:equatable/equatable.dart';

import '../../../core/robot/robot_speed.dart';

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
