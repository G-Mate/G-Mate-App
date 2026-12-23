import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../rules/domain/app_rules.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import 'widgets/home_clock.dart';

/// 안내 모드 홈(대기) 화면.
///
/// 왼쪽에 인사말과 시계, 오른쪽에 메뉴 셋을 세로로 둔다. 가운데 [길 찾기]가 가장
/// 크다. 인사말 영역을 [adminHoldDuration] 동안 누르고 있으면 관리 모드 PIN으로 간다.
///
/// 들어오면 인사를 읽고, 누르지 않으면 메뉴 이름을 말할 수 있다고 안내한다.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// 방문객이 우연히 들어가지 않도록 길게 누르는 시간.
  /// app-defaults.yaml(`timers.adminHoldSeconds`)에서 읽는다.
  static Duration get adminHoldDuration => AppRules.current.defaults.adminHold;

  /// 메뉴 줄 높이: 위아래 줄 200, 가운데 줄 400 (1280x800 기준).
  static const _sideRowFlex = 2;
  static const _mainRowFlex = 4;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final text = context.textStyles;
    return VoiceGuideScope(
      onCommand: (context, command) => switch (command) {
        VoiceScripts.guideCommand => context.push(AppRoutes.placeSelect),
        VoiceScripts.tourCommand => context.push(AppRoutes.tourSelect),
        VoiceScripts.overviewCommand => context.push(AppRoutes.schoolOverview),
        _ => null,
      },
      child: GmScreen(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final menuLeft = constraints.maxWidth * GmSideLayout.panelFraction;
            return Stack(
              children: [
                Positioned(
                  left: AppSpacing.panelPadding,
                  top: AppSpacing.panelPadding,
                  bottom: AppSpacing.panelPadding,
                  width: menuLeft - AppSpacing.panelPadding * 2,
                  child: RawGestureDetector(
                    behavior: HitTestBehavior.opaque,
                    gestures: {
                      LongPressGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            LongPressGestureRecognizer
                          >(
                            () => LongPressGestureRecognizer(
                              duration: adminHoldDuration,
                            ),
                            (r) =>
                                r.onLongPress = () =>
                                    context.push(AppRoutes.adminPin),
                          ),
                    },
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('무엇을\n도와드릴까요?', style: text.displayMedium),
                    ),
                  ),
                ),
                const Positioned(
                  left: AppSpacing.panelPadding,
                  bottom: 44,
                  child: HomeClock(),
                ),
                Positioned(
                  left: menuLeft,
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Column(
                    children: [
                      Expanded(
                        flex: _sideRowFlex,
                        child: _MenuRow(
                          title: '학교 개요',
                          icon: Icons.home_rounded,
                          onTap: () => context.push(AppRoutes.schoolOverview),
                        ),
                      ),
                      Expanded(
                        flex: _mainRowFlex,
                        child: _MenuRow(
                          title: '길 찾기',
                          description: '가고 싶은 곳까지 데려다 드려요',
                          icon: Icons.navigation_rounded,
                          background: semantic.fill,
                          main: true,
                          onTap: () => context.push(AppRoutes.placeSelect),
                        ),
                      ),
                      Expanded(
                        flex: _sideRowFlex,
                        child: _MenuRow(
                          title: '학교 투어',
                          icon: Icons.flag_rounded,
                          onTap: () => context.push(AppRoutes.tourSelect),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 홈 메뉴 한 줄. 가운데 줄([main])은 면 색 바탕에 글자와 아이콘이 크다.
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.title,
    required this.icon,
    required this.onTap,
    this.description,
    this.background,
    this.main = false,
  });

  final String title;
  final String? description;
  final IconData icon;
  final Color? background;
  final bool main;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final text = context.textStyles;
    final color = main ? context.colors.onSurface : semantic.textSecondary;
    final description = this.description;
    return Semantics(
      button: true,
      label: description == null ? title : '$title. $description',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          color: background,
          padding: const EdgeInsets.fromLTRB(56, 0, 64, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: main
                          ? text.displayLarge?.copyWith(height: 1.25)
                          : text.headlineLarge?.copyWith(
                              fontSize: 44,
                              height: 1.25,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -44 * 0.025,
                              color: color,
                            ),
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        description,
                        style: text.bodyLarge?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(icon, size: main ? 104 : 40, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
