import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';
import '../theme/app_tokens.dart';
import 'gm_back_button.dart';
import 'gm_keep_all_text.dart';

/// 왼쪽 글 패널과 오른쪽 큰 사진으로 나뉜 화면. 장소 확인, 이동 중, 도착, 투어 확인,
/// PIN이 쓴다 (1280x800 기준 왼쪽 533).
///
/// [bottomBar]가 있으면 사진은 그 줄 위(688dp)에서 끝나고, 줄은 오른쪽 아래에
/// 높이 88, 아래 여백 12로 놓인다. 없으면 사진이 화면 높이를 다 채운다.
class GmSideLayout extends StatelessWidget {
  const GmSideLayout({
    super.key,
    required this.panel,
    required this.right,
    this.bottomBar,
  });

  /// 왼쪽 글 패널 ([GmPanel]).
  final Widget panel;

  /// 오른쪽 내용(보통 사진).
  final Widget right;

  /// 오른쪽 아래 버튼 줄.
  final Widget? bottomBar;

  /// 화면 너비 대비 왼쪽 패널 너비 (533 / 1280).
  static const panelFraction = 533 / 1280;
  static const barHeight = AppSize.buttonLarge;
  static const barBottom = 12.0;
  static const barGap = 12.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final panelWidth = constraints.maxWidth * panelFraction;
          final bar = bottomBar;
          return Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: panelWidth,
                child: panel,
              ),
              Positioned(
                left: panelWidth,
                right: 0,
                top: 0,
                bottom: bar == null ? 0 : barHeight + barBottom + barGap,
                child: right,
              ),
              if (bar != null)
                Positioned(
                  left: panelWidth,
                  right: 0,
                  bottom: barBottom,
                  height: barHeight,
                  child: bar,
                ),
            ],
          );
        },
      ),
    );
  }
}

/// [GmSideLayout]의 왼쪽 패널: 맨 위 줄(뒤로 또는 상태), 가운데 제목과 부제, 아래 버튼.
class GmPanel extends StatelessWidget {
  const GmPanel({
    super.key,
    required this.title,
    this.top,
    this.subtitle,
    this.extra,
    this.below,
    this.bottom,
    this.titleStyle,
  });

  /// 맨 위 줄(높이 56)에 둘 위젯. 보통 [GmBackButton]이나 [GmStatusLabel].
  final Widget? top;
  final String title;

  /// 제목 크기·굵기를 바꿀 때. 기본은 장소 이름 크기(88).
  final TextStyle? titleStyle;
  final String? subtitle;

  /// 부제 아래에 둘 글(예: 투어 단계 수).
  final Widget? extra;

  /// 제목 묶음 아래, 패널 맨 아래까지 남는 자리를 채우는 위젯(투어 장소 목록).
  /// 있으면 제목 묶음은 그대로 두고 이 자리만 늘고 줄어, 넘치면 안에서 스크롤한다.
  final Widget? below;

  /// 패널 맨 아래에 둘 위젯(최소 72dp 자리를 둔다). [below]가 있으면 쓰지 않는다.
  final Widget? bottom;

  /// 이름이 길면 글자를 줄여 패널 너비(437dp) 안에 두세 줄로 들어가게 한다.
  TextStyle _autoSized(TextStyle base) {
    final n = title.replaceAll(RegExp(r'\s'), '').length;
    final size = n <= 5 ? 88.0 : (n <= 7 ? 72.0 : (n <= 10 ? 60.0 : 48.0));
    return base.copyWith(fontSize: size, letterSpacing: -size * 0.035);
  }

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return Padding(
      // [below]는 화면 아래 끝까지 채우므로 아래 여백을 두지 않는다. 안쪽 목록이 직접 둔다.
      padding: EdgeInsets.fromLTRB(
        AppSpacing.panelPadding,
        AppSpacing.panelPadding,
        AppSpacing.panelPadding,
        below == null ? AppSpacing.panelPadding : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: GmBackButton.size,
            child: Align(alignment: Alignment.centerLeft, child: top),
          ),
          const Spacer(),
          GmKeepAllText(
            title,
            style: titleStyle ?? _autoSized(text.displayLarge!),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 20),
            GmKeepAllText(
              subtitle!,
              style: text.bodyLarge?.copyWith(
                color: context.appColors.textSecondary,
              ),
            ),
          ],
          ?extra,
          if (below != null)
            Expanded(
              child: Align(alignment: Alignment.topLeft, child: below),
            )
          else ...[
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: AppSize.buttonMedium,
              child: Align(alignment: Alignment.bottomCenter, child: bottom),
            ),
          ],
        ],
      ),
    );
  }
}

/// 초록 점과 글: 이동 중, 안내를 마쳤어요 같은 상태 표시.
class GmStatusLabel extends StatelessWidget {
  const GmStatusLabel({super.key, required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color ?? AppColors.success,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: context.textStyles.titleSmall?.copyWith(
            color: context.colors.onSurface,
          ),
        ),
      ],
    );
  }
}
