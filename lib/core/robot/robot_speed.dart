/// temi가 장소로 이동하는 빠르기. temi SDK `SpeedLevel`의 SLOW, MEDIUM, HIGH와 같다.
enum RobotSpeed {
  slow('느리게'),
  medium('보통'),
  high('빠르게');

  const RobotSpeed(this.label);

  /// 화면 글자.
  final String label;
}
