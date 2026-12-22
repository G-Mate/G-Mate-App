import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';
import '../theme/app_tokens.dart';

enum GmButtonVariant {
  /// 화면의 주 행동 ([안내 시작], [마침]). 파랑.
  primary,

  /// 보조 행동 ([다른 곳 고르기]). 면 색.
  secondary,

  /// 윤곽선만 있는 버튼 ([안내 완료]).
  outline,

  /// 멈춤 ([안내 중지]). 빨강.
  danger,
}

enum GmButtonSize {
  /// 화면 아래 버튼 줄 (88dp, 모서리 12).
  large,

  /// 왼쪽 패널 버튼 (72dp, 모서리 10).
  medium,

  /// 관리 모드 전용 (48dp, 모서리 8). 방문객 화면에는 쓰지 않는다.
  small,
}

/// G-Mate 공통 버튼. 장식 없이 면 색과 글자만 쓴다.
class GmButton extends StatelessWidget {
  const GmButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = GmButtonVariant.primary,
    this.size = GmButtonSize.medium,
    this.expanded = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GmButtonVariant variant;
  final GmButtonSize size;

  /// true면 부모 너비를 가득 채운다.
  final bool expanded;

  /// true면 라벨 대신 진행 표시를 보여 주고 누를 수 없다.
  final bool loading;

  double get _height => switch (size) {
    GmButtonSize.large => AppSize.buttonLarge,
    GmButtonSize.medium => AppSize.buttonMedium,
    GmButtonSize.small => AppSize.buttonSmall,
  };

  double get _radius => switch (size) {
    GmButtonSize.large => AppRadius.md,
    GmButtonSize.medium => 10,
    GmButtonSize.small => AppRadius.sm,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.appColors;
    final text = context.textStyles;

    final labelStyle = switch (size) {
      GmButtonSize.large => text.labelLarge,
      GmButtonSize.medium => text.labelMedium,
      GmButtonSize.small => text.labelSmall,
    };

    final (Color bg, Color fg, BorderSide side) = switch (variant) {
      GmButtonVariant.primary => (
        AppColors.primary,
        Colors.white,
        BorderSide.none,
      ),
      GmButtonVariant.secondary => (
        semantic.fill,
        colors.onSurface,
        BorderSide.none,
      ),
      GmButtonVariant.outline => (
        Colors.transparent,
        colors.onSurface,
        BorderSide(color: semantic.textDisabled, width: 2),
      ),
      GmButtonVariant.danger => (
        AppColors.danger,
        Colors.white,
        BorderSide.none,
      ),
    };

    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(_height, _height)),
      fixedSize: WidgetStatePropertyAll(Size.fromHeight(_height)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.lg - 4),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radius)),
      ),
      side: WidgetStatePropertyAll(side),
      textStyle: WidgetStatePropertyAll(labelStyle),
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? semantic.fill : bg,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? semantic.textDisabled : fg,
      ),
      overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: 0.08)),
    );

    final Widget child = loading
        ? SizedBox.square(
            dimension: AppSize.iconSm,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: semantic.textSecondary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppSize.iconSm),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final button = FilledButton(
      onPressed: loading ? null : onPressed,
      style: style,
      child: child,
    );

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      enabled: onPressed != null && !loading,
      child: expanded
          ? SizedBox(width: double.infinity, child: button)
          : button,
    );
  }
}
