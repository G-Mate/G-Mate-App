import 'package:flutter/material.dart';

/// 화면 하나의 색 묶음. 어둡게/밝게 두 벌이 있다.
///
/// 화면에서는 이 값을 직접 쓰지 말고 `Theme.of(context).colorScheme` 또는
/// `context.appColors`(의미 색)를 통해 꺼내 쓴다. 그래야 설정에서 테마를 바꿀 때 같이 바뀐다.
@immutable
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.background,
    required this.text,
    required this.textSecondary,
    required this.line,
    required this.fill,
    required this.fillStrong,
    required this.hint,
    required this.segmentOn,
    required this.segmentOnText,
  });

  final Brightness brightness;

  /// 화면 바탕.
  final Color background;

  /// 기본 글자.
  final Color text;

  /// 보조 글자.
  final Color textSecondary;

  /// 목록 줄과 테두리.
  final Color line;

  /// 세그먼트, 키패드, 보조 버튼, 검색 칸의 면.
  final Color fill;

  /// 면 위에서 한 단계 더 도드라지는 면(슬라이더 길, 고른 세그먼트 등).
  final Color fillStrong;

  /// 비활성 글자와 윤곽선(빈 PIN 칸, 라디오 테두리).
  final Color hint;

  /// 세그먼트에서 고른 칸의 면과 그 위 글자.
  final Color segmentOn;
  final Color segmentOnText;

  static const dark = AppPalette(
    brightness: Brightness.dark,
    background: Color(0xFF101113),
    text: Color(0xFFF2F2F3),
    textSecondary: Color(0xFFB9BABF),
    line: Color(0xFF2F3034),
    fill: Color(0xFF26272A),
    fillStrong: Color(0xFF3A3B3F),
    hint: Color(0xFF7C7E86),
    segmentOn: Color(0xFFF2F2F3),
    segmentOnText: Color(0xFF171A20),
  );

  static const light = AppPalette(
    brightness: Brightness.light,
    background: Color(0xFFFFFFFF),
    text: Color(0xFF171A20),
    textSecondary: Color(0xFF5C5E62),
    line: Color(0xFFDFE0E3),
    fill: Color(0xFFEDEEF0),
    fillStrong: Color(0xFFD9DADD),
    hint: Color(0xFF8E9096),
    segmentOn: Color(0xFF171A20),
    segmentOnText: Color(0xFFFFFFFF),
  );
}

/// 테마와 상관없이 같은 색.
abstract final class AppColors {
  /// 주 버튼, 고른 라디오, 현재 점.
  static const primary = Color(0xFF3E6AE1);

  /// 안내·투어 중지.
  static const danger = Color(0xFFC9252D);

  /// 상태 점(이동 중, 안내를 마쳤어요).
  static const success = Color(0xFF2FBF71);

  /// 사진 위에 얹는 설명·버튼의 글자와 면.
  static const onPhoto = Color(0xFFFFFFFF);
  static const photoScrim = Color(0x940A0B0D); // 검정 58%
  static const photoButton = Color(0x29FFFFFF); // 흰색 16%
  static const photoButtonSolid = Color(0xC70A0B0D); // 검정 78%
}
