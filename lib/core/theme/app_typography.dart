import 'package:flutter/material.dart';

/// 글자 크기 체계 (1280x800 가로 태블릿 기준).
///
/// 방문객이 60cm~1m 떨어져 읽으므로 일반 앱보다 크다. 글꼴은 Pretendard
/// (assets/fonts/pretendard)이고 제목은 600, 큰 글자일수록 자간을 좁힌다. 장식은 두지 않는다.
abstract final class AppTypography {
  static const String fontFamily = 'Pretendard';

  static TextStyle _style(
    double size,
    FontWeight weight, {
    double height = 1.25,
    double tracking = -0.025,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: size * tracking,
  );

  /// [text]는 기본 글자색. 보조 글자색은 화면에서 `appColors.textSecondary`로 덮어쓴다.
  static TextTheme textTheme(Color text) => TextTheme(
    // 장소 이름(확인·도착), 길 찾기 메뉴
    displayLarge: _style(88, FontWeight.w600, height: 1.14, tracking: -0.035),
    // 홈 인사말, 이동 중 안내문
    displayMedium: _style(72, FontWeight.w600, height: 1.14, tracking: -0.035),
    // 투어 이름
    displaySmall: _style(52, FontWeight.w600, height: 1.25, tracking: -0.025),
    // 화면 제목
    headlineLarge: _style(
      46,
      FontWeight.w600,
      height: 56 / 46,
      tracking: -0.03,
    ),
    headlineMedium: _style(36, FontWeight.w600),
    headlineSmall: _style(32, FontWeight.w600),
    // 카드 이름, 버튼 윗줄
    titleLarge: _style(28, FontWeight.w600),
    titleMedium: _style(26, FontWeight.w600),
    titleSmall: _style(22, FontWeight.w500),
    // 부제, 본문, 보조 글
    bodyLarge: _style(28, FontWeight.w400),
    bodyMedium: _style(24, FontWeight.w400),
    bodySmall: _style(22, FontWeight.w400),
    // 버튼
    labelLarge: _style(28, FontWeight.w600),
    labelMedium: _style(26, FontWeight.w600),
    labelSmall: _style(20, FontWeight.w500, tracking: -0.01),
  ).apply(fontFamily: fontFamily, bodyColor: text, displayColor: text);
}
