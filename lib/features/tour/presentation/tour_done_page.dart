import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import '../../speech/presentation/widgets/idle_home_timer.dart';
import 'bloc/tour_detail_cubit.dart';
import 'tour_widgets.dart';

/// 학교 투어 - 끝. 마쳤음을 알리고 처음으로 돌아간다.
class TourDonePage extends StatelessWidget {
  const TourDonePage({super.key});

  /// 버튼 줄의 [다른 코스 보기] : [처음으로] 너비 비율.
  static const _otherFlex = 3;
  static const _homeFlex = 7;

  @override
  Widget build(BuildContext context) {
    // 마침 멘트는 시퀀스가 들려 주었으니, 기다렸다가 다른 코스·처음으로만 안내한다.
    return VoiceGuideScope(
      onCommand: (context, command) {
        if (command == VoiceScripts.cancelCommand) {
          context.go(AppRoutes.tourSelect);
        } else if (command == VoiceScripts.doneCommand) {
          context.go(AppRoutes.home);
        }
      },
      child: BlocListener<TourDetailCubit, TourDetailState>(
        listenWhen: (a, b) => a.isLoading && !b.isLoading,
        listener: (context, state) =>
            context.read<VoiceGuideCubit>().start(VoiceScripts.tourDone),
        // 안내를 다 하고도 아무 명령이 없으면 홈으로 돌아간다.
        child: IdleHomeTimer(active: true, child: _content()),
      ),
    );
  }

  Widget _content() {
    return BlocBuilder<TourDetailCubit, TourDetailState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final tour = state.tour;
        if (tour == null) return const TourNotFound();

        return GmSideLayout(
          panel: GmPanel(
            title: '둘러봐 주셔서\n고마워요',
            titleStyle: context.textStyles.displayMedium,
            subtitle: '궁금한 곳은 길 찾기로 다시 가 볼 수 있어요',
          ),
          right: tourArt(imageUrl: tour.imageUrl),
          bottomBar: Row(
            children: [
              Expanded(
                flex: _otherFlex,
                child: GmButton(
                  label: '다른 코스',
                  variant: GmButtonVariant.secondary,
                  size: GmButtonSize.large,
                  expanded: true,
                  onPressed: () => context.go(AppRoutes.tourSelect),
                ),
              ),
              const SizedBox(width: GmSideLayout.barGap),
              Expanded(
                flex: _homeFlex,
                child: GmButton(
                  label: '처음으로',
                  size: GmButtonSize.large,
                  expanded: true,
                  onPressed: () => context.go(AppRoutes.home),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
