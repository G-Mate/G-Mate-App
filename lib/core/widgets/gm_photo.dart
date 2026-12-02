import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';

/// 센터에서 등록한 이미지 주소를 사진 자리에 그린다.
///
/// 주소가 없거나 받지 못하면(오프라인 등) 빈 면으로 둔다.
class GmPhoto extends StatelessWidget {
  const GmPhoto({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final blank = ColoredBox(color: context.colors.surfaceContainerHighest);
    final url = this.url;
    if (url == null) return blank;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => blank,
    );
  }
}
