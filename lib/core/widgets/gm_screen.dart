import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';
import '../theme/app_tokens.dart';
import 'gm_back_button.dart';

/// 키오스크 화면 공통 틀: 바탕색 위에 내용을 놓는다. 키보드가 올라와도 배치를 밀어 올리지 않는다.
class GmScreen extends StatelessWidget {
  const GmScreen({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(resizeToAvoidBottomInset: false, body: child);
  }
}

/// 위 줄(뒤로, 제목, 오른쪽 동작)과 그 아래 내용으로 이루어진 화면.
/// 장소 선택, 투어 선택, 학교 개요, 설정이 쓴다.
class GmHeaderScreen extends StatelessWidget {
  const GmHeaderScreen({
    super.key,
    required this.title,
    required this.onBack,
    required this.child,
    this.actions = const [],
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenHorizontal,
    ),
  });

  final String title;
  final VoidCallback onBack;

  /// 제목줄 오른쪽에 둘 위젯(검색 칸, 저장 버튼 등).
  final List<Widget> actions;
  final Widget child;

  /// 내용의 좌우 여백. 넘기는 줄처럼 화면 끝까지 펼칠 때는 0으로 둔다.
  final EdgeInsets contentPadding;

  /// 제목줄 높이와 내용이 시작하는 높이.
  static const headerHeight = 72.0;
  static const headerTop = 32.0;
  static const contentTop = 136.0;

  @override
  Widget build(BuildContext context) {
    return GmScreen(
      child: Stack(
        children: [
          Positioned(
            left: AppSpacing.screenHorizontal,
            right: AppSpacing.screenHorizontal,
            top: headerTop,
            height: headerHeight,
            child: Row(
              children: [
                GmBackButton(onPressed: onBack),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.headlineLarge,
                  ),
                ),
                for (final action in actions) ...[
                  const SizedBox(width: AppSpacing.sm),
                  action,
                ],
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: contentTop,
            bottom: 0,
            child: Padding(padding: contentPadding, child: child),
          ),
        ],
      ),
    );
  }
}
