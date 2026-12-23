/// temi가 장소로 이동하는 빠르기. 0.1 m/s 단위 정수로 다룬다(7 = 0.7 m/s).
///
/// 소수 오차를 피하려고 정수로 저장하고 비교하며, temi에 넘길 때만 m/s로 바꾼다.
abstract final class GoToSpeed {
  static const min = 1;
  static const max = 15;

  /// 처음 값(0.7 m/s).
  static const initial = 7;

  static int clamp(int tenths) => tenths.clamp(min, max);

  /// 화면에 보이는 숫자 글(예: `0.7`).
  static String text(int tenths) => (tenths / 10).toStringAsFixed(1);

  /// temi `setCurrentGoToSpeed`에 넘기는 m/s 값.
  static double metersPerSecond(int tenths) => tenths / 10;
}

/// 이동 속도를 한 번에 고르는 값. 누르면 [GoToSpeed] 숫자가 이 값으로 바뀐다.
enum RobotSpeed {
  slow('느리게', 4),
  medium('보통', 7),
  high('빠르게', 10);

  const RobotSpeed(this.label, this.tenths);

  /// 화면 글자.
  final String label;

  /// 0.1 m/s 단위 값.
  final int tenths;
}
