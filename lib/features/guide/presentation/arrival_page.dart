import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../place/presentation/bloc/place_detail_cubit.dart';
import '../../place/presentation/place_not_found.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import '../../speech/presentation/widgets/idle_home_timer.dart';

/// 길 찾기 - 도착. 시퀀스가 도착 멘트와 설명을 이미 들려 주었으므로, 화면은 장소
/// 이름과 "도착했어요"만 크게 보이고 [마침]으로 처음 화면으로 돌아간다.
/// 왼쪽 위 뒤로 가기는 장소 선택으로 간다.
class ArrivalPage extends StatelessWidget {
  const ArrivalPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 누르지 않으면 '마침'을 말할 수 있다고 안내하고, 한참 지나면 홈으로 돌아간다.
    return VoiceGuideScope(
      onCommand: (context, command) {
        if (command == VoiceScripts.doneCommand) context.go(AppRoutes.home);
      },
      child: BlocConsumer<PlaceDetailCubit, PlaceDetailState>(
        listenWhen: (a, b) => a.isLoading && !b.isLoading,
        listener: (context, state) {
          if (state.place != null) {
            context.read<VoiceGuideCubit>().start(VoiceScripts.arrival);
          }
        },
        builder: (context, state) {
          if (state.isLoading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final place = state.place;
          if (place == null) return const PlaceNotFound();
          return IdleHomeTimer(
            active: true,
            child: GmSideLayout(
              panel: GmPanel(
                top: GmBackButton(
                  onPressed: () => context.go(AppRoutes.placeSelect),
                ),
                title: place.name,
                subtitle: '도착했어요',
              ),
              right: GmPhoto(url: place.imageUrl),
              bottomBar: GmButton(
                label: '마침',
                size: GmButtonSize.large,
                expanded: true,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ),
          );
        },
      ),
    );
  }
}
