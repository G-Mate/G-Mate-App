import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';

/// 모든 화면에서 같은 모양으로 쓰는 뒤로 가기 버튼 (화살표만, 터치 영역 56dp).
///
/// 화살표가 화면 여백 선에 맞도록 터치 영역이 왼쪽 여백 쪽으로 14dp 나가 있다.
class GmBackButton extends StatelessWidget {
  const GmBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  static const size = 56.0;
  static const _outset = 14.0;
  static const _iconSize = 30.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size - _outset,
      height: size,
      child: OverflowBox(
        minWidth: size,
        maxWidth: size,
        alignment: Alignment.centerRight,
        child: Semantics(
          button: true,
          label: '뒤로',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: SizedBox(
              width: size,
              height: size,
              child: Padding(
                padding: const EdgeInsets.only(left: _outset),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(
                    Icons.arrow_back_rounded,
                    size: _iconSize,
                    color: context.colors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
