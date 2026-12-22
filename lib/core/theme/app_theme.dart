import 'package:flutter/material.dart';

import 'app_semantic_colors.dart';
import 'app_tokens.dart';

/// 앱 전체 테마. 어둡게([dark])와 밝게([light]) 두 벌이고, 설정의 화면 테마로 고른다.
///
/// 장식 없이 바탕, 글자, 선, 면 네 가지와 파랑 하나(주 버튼)로만 그린다.
abstract final class AppTheme {
  static ColorScheme _scheme(AppPalette p) => ColorScheme(
    brightness: p.brightness,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.primary,
    onSecondary: Colors.white,
    error: AppColors.danger,
    onError: Colors.white,
    surface: p.background,
    onSurface: p.text,
    onSurfaceVariant: p.textSecondary,
    surfaceContainerLowest: p.background,
    surfaceContainerLow: p.background,
    surfaceContainer: p.fill,
    surfaceContainerHigh: p.fill,
    surfaceContainerHighest: p.fill,
    outline: p.hint,
    outlineVariant: p.line,
    scrim: Colors.black54,
    surfaceTint: Colors.transparent,
  );

  static ThemeData dark() => _build(AppPalette.dark);

  static ThemeData light() => _build(AppPalette.light);

  static ThemeData _build(AppPalette p) {
    final textTheme = AppTypography.textTheme(p.text);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.lg);

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: _scheme(p),
      scaffoldBackgroundColor: p.background,
      fontFamily: AppTypography.fontFamily,
      textTheme: textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      splashFactory: NoSplash.splashFactory,
      extensions: [AppSemanticColors.of(p)],
      iconTheme: IconThemeData(size: AppSize.iconMd, color: p.text),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size.square(AppSize.touchTargetMin),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelSmall,
          foregroundColor: p.text,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(AppSize.touchTargetMin),
          iconSize: AppSize.iconMd,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.fill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: p.hint),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide.none,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.fill,
        barrierColor: Colors.black54,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.fill,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: p.fillStrong,
        linearMinHeight: 8,
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: p.text,
        inactiveTrackColor: p.fillStrong,
        thumbColor: p.brightness == Brightness.dark ? Colors.white : p.text,
        overlayColor: Colors.transparent,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
        trackShape: const RoundedRectSliderTrackShape(),
      ),
    );
  }

  /// 관리 모드처럼 가까이서 조작하는 화면용 촘촘한 테마.
  ///
  /// 방문객 화면보다 글자를 한 단계 줄이고 입력창 여백을 좁힌다.
  /// 누르는 요소는 최소 [AppSize.buttonSmall](48dp)를 지킨다.
  static ThemeData dense(ThemeData base) {
    final textTheme = base.textTheme.apply(fontSizeFactor: 0.8);
    return base.copyWith(
      textTheme: textTheme,
      visualDensity: VisualDensity.compact,
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: base.colorScheme.outline,
        ),
      ),
    );
  }
}
