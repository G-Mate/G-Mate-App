import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';

/// 코스 카드와 확인 화면의 그림 자리.
Widget tourArt({String? imageUrl}) => GmPhoto(
  url: imageUrl,
  fallback: const GmPlaceArt(icon: GmIcons.tour),
);

/// 키로 들어온 코스가 없을 때 보여 주는 화면.
class TourNotFound extends StatelessWidget {
  const TourNotFound({super.key});

  @override
  Widget build(BuildContext context) {
    return GmScaffold(
      body: GmEmptyState(
        icon: Icons.wrong_location_outlined,
        title: '코스를 찾을 수 없어요',
        action: GmButton(
          label: '처음으로',
          icon: Icons.home_outlined,
          variant: GmButtonVariant.outline,
          onPressed: () => context.go(AppRoutes.home),
        ),
      ),
    );
  }
}
