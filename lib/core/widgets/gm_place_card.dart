import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';
import '../theme/app_tokens.dart';
import 'gm_photo.dart';

/// 장소 선택의 카드: 사진 위, 아래에 이름(왼쪽)과 지역(오른쪽). 장식 없이 사진이 중심이다.
class GmPlaceCard extends StatelessWidget {
  const GmPlaceCard({
    super.key,
    required this.name,
    required this.onTap,
    this.region = '',
    this.imageUrl,
  });

  final String name;

  /// 이름 오른쪽에 작게 보이는 지역(예: `1층 내부`). 비면 보이지 않는다.
  final String region;
  final String? imageUrl;
  final VoidCallback onTap;

  static const photoHeight = 236.0;
  static const labelGap = 14.0;

  /// 사진 아래 글 줄 높이(28 * 1.25).
  static const labelHeight = 35.0;

  /// 카드 한 장의 높이.
  static const extent = photoHeight + labelGap + labelHeight;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return Semantics(
      button: true,
      label: region.isEmpty ? name : '$name, $region',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: photoHeight,
                child: GmPhoto(url: imageUrl),
              ),
            ),
            const SizedBox(height: labelGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge,
                  ),
                ),
                if (region.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    region,
                    maxLines: 1,
                    style: text.bodySmall?.copyWith(
                      color: context.appColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
