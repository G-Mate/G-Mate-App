import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';
import '../theme/app_tokens.dart';

/// 화면 머리말 오른쪽에 두는 검색 칸 (480x64dp, 한 줄, 면 색).
class GmSearchField extends StatelessWidget {
  const GmSearchField({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.width = defaultWidth,
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final double width;

  static const defaultWidth = 480.0;
  static const height = 64.0;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final style = context.textStyles.bodyMedium;
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        color: semantic.fill,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 28, color: semantic.textSecondary),
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              // 검색어는 한 줄만 받는다 (줄바꿈 없음, 엔터는 검색 완료).
              maxLines: 1,
              textInputAction: TextInputAction.search,
              style: style,
              cursorColor: context.colors.onSurface,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: style?.copyWith(color: semantic.textDisabled),
                filled: false,
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
