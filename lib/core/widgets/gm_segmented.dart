import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';

/// 칸 중 하나를 고르는 세그먼트 (이동 속도, 화면 테마). 고른 칸은 글자색 면으로 뒤집힌다.
class GmSegmented<T> extends StatelessWidget {
  const GmSegmented({
    super.key,
    required this.semanticLabel,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String semanticLabel;

  /// 칸 이름과 값.
  final List<(String, T)> options;
  final T value;
  final ValueChanged<T> onChanged;

  static const _cellWidth = 132.0;
  static const _cellHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final text = context.textStyles;
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: semantic.fill,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, (label, v)) in options.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Semantics(
                button: true,
                selected: v == value,
                label: label,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(v),
                  child: Container(
                    width: _cellWidth,
                    height: _cellHeight,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == value
                          ? semantic.segmentOn
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      label,
                      style: text.labelMedium?.copyWith(
                        color: v == value
                            ? semantic.segmentOnText
                            : semantic.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
