import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../rules/domain/app_rules.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import 'widgets/home_clock.dart';
import 'widgets/menu_carousel.dart';

/// 안내 모드 홈(대기) 화면.
///
/// 왼쪽에 인사말과 시계, 오른쪽에 메뉴 셋을 세로로 둔다. 메뉴는 위아래로 밀어 넘기고
/// ([MenuCarousel]) 가운데에 온 메뉴가 가장 크다.
/// 인사말 영역을 [adminHoldDuration] 동안 누르고 있으면 관리 모드 PIN으로 간다.
///
/// 들어오면 인사를 읽고, 누르지 않으면 메뉴 이름을 말할 수 있다고 안내한다.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// 방문객이 우연히 들어가지 않도록 길게 누르는 시간.
  /// app-defaults.yaml(`timers.adminHoldSeconds`)에서 읽는다.
  static Duration get adminHoldDuration => AppRules.current.defaults.adminHold;

  @override
  Widget build(BuildContext context) {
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
                  child: MenuCarousel(
                    items: [
                      HomeMenuItem(
                        title: '학교 개요',
                        description: '우리 학교를 한눈에 알아봐요',
                        icon: Icons.home_rounded,
                        onTap: () => context.push(AppRoutes.schoolOverview),
                      ),
                      HomeMenuItem(
                        title: '길 찾기',
                        description: '가고 싶은 곳까지 데려다 드려요',
                        icon: Icons.navigation_rounded,
                        onTap: () => context.push(AppRoutes.placeSelect),
                      ),
                      HomeMenuItem(
                        title: '학교 투어',
                        description: '코스를 따라 학교를 둘러봐요',
                        icon: Icons.flag_rounded,
                        onTap: () => context.push(AppRoutes.tourSelect),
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
