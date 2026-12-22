import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material [ColorScheme]에 없는 의미 색 (성공, 위험, 보조 글자, 면, 선).
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.danger,
    required this.textSecondary,
    required this.textDisabled,
    required this.line,
    required this.fill,
    required this.fillStrong,
    required this.segmentOn,
    required this.segmentOnText,
  });

  factory AppSemanticColors.of(AppPalette p) => AppSemanticColors(
    success: AppColors.success,
    danger: AppColors.danger,
    textSecondary: p.textSecondary,
    textDisabled: p.hint,
    line: p.line,
    fill: p.fill,
    fillStrong: p.fillStrong,
    segmentOn: p.segmentOn,
    segmentOnText: p.segmentOnText,
  );

  static final dark = AppSemanticColors.of(AppPalette.dark);
  static final light = AppSemanticColors.of(AppPalette.light);

  final Color success;
  final Color danger;
  final Color textSecondary;

  /// 비활성 글자와 윤곽선.
  final Color textDisabled;
  final Color line;
  final Color fill;
  final Color fillStrong;
  final Color segmentOn;
  final Color segmentOnText;

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? danger,
    Color? textSecondary,
    Color? textDisabled,
    Color? line,
    Color? fill,
    Color? fillStrong,
    Color? segmentOn,
    Color? segmentOnText,
  }) => AppSemanticColors(
    success: success ?? this.success,
    danger: danger ?? this.danger,
    textSecondary: textSecondary ?? this.textSecondary,
    textDisabled: textDisabled ?? this.textDisabled,
    line: line ?? this.line,
    fill: fill ?? this.fill,
    fillStrong: fillStrong ?? this.fillStrong,
    segmentOn: segmentOn ?? this.segmentOn,
    segmentOnText: segmentOnText ?? this.segmentOnText,
  );

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      line: Color.lerp(line, other.line, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      fillStrong: Color.lerp(fillStrong, other.fillStrong, t)!,
      segmentOn: Color.lerp(segmentOn, other.segmentOn, t)!,
      segmentOnText: Color.lerp(segmentOnText, other.segmentOnText, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppSemanticColors get appColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.dark;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textStyles => Theme.of(this).textTheme;
}
