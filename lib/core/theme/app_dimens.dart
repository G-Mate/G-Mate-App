/// 간격 (4dp 단위).
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;

  /// 화면 가장자리 여백 (가로 10인치 태블릿 기준).
  static const double screenHorizontal = 48;
  static const double screenVertical = 32;

  /// 왼쪽 패널 안쪽 여백과 너비(1280 기준 533).
  static const double panelPadding = 48;
}

/// 모서리 둥글기.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double full = 999;
}

/// 터치 대상과 아이콘 크기.
///
/// 키오스크는 허리 높이에서 서서 누르므로 버튼 최소 높이를 56dp로 잡는다.
abstract final class AppSize {
  static const double touchTargetMin = 56;

  /// 화면 아래 버튼 줄([안내 시작] 등).
  static const double buttonLarge = 88;

  /// 왼쪽 패널 버튼([안내 중지] 등).
  static const double buttonMedium = 72;
  static const double buttonSmall = 48; // 관리 모드 전용

  static const double iconSm = 24;
  static const double iconMd = 32;
  static const double iconLg = 48;
  static const double iconXl = 72;
}

/// 애니메이션 시간.
abstract final class AppDuration {
  static const fast = Duration(milliseconds: 120);
  static const normal = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 320);
}
