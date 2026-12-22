import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import 'bloc/tour_bloc.dart';
import 'tour_widgets.dart';

/// 학교 투어 - 진행. 왼쪽에 어떤 코스인지, 오른쪽에 몇 단계째인지 크게 보여 준다.
///
/// 이동과 설명은 temi가 시퀀스로 하므로 화면은 진행만 보여 준다. 끝까지
/// 재생하면 투어 끝으로, [투어 중지]를 누르면 홈으로 간다.
class TourRunPage extends StatelessWidget {
  const TourRunPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 코스 확인에서 push로 들어오므로, 투어 중에는 뒤로 가기를 막고
    // [투어 중지]로만 나간다.
    return PopScope(
      canPop: false,
      child: VoiceGuideScope(
        onCommand: (context, command) {
          if (command == VoiceScripts.stopCommand) {
            context.read<TourBloc>().add(const TourStopRequested());
          }
        },
        // 시작하면 '투어 중지'로 멈출 수 있다고 알리고 듣는다.
        child: BlocListener<TourBloc, TourState>(
          listenWhen: (a, b) =>
              a.phase == TourPhase.loading && b.phase == TourPhase.playing,
          listener: (context, _) =>
              context.read<VoiceGuideCubit>().start(VoiceScripts.tourMoving),
          child: _content(),
        ),
      ),
    );
  }

  Widget _content() {
    return BlocConsumer<TourBloc, TourState>(
      listenWhen: (prev, next) => prev.phase != next.phase,
      listener: (context, state) {
        switch (state.phase) {
          case TourPhase.finished:
            context.go(AppRoutes.tourDone(state.tour!.key));
          case TourPhase.stopped:
            context.go(AppRoutes.home);
          default:
            break;
        }
      },
      builder: (context, state) {
        if (state.phase == TourPhase.notFound) return const TourNotFound();
        final tour = state.tour;
        if (tour == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final bloc = context.read<TourBloc>();
        final failed = state.phase == TourPhase.failed;

        return GmSideLayout(
          panel: GmPanel(
            top: GmStatusLabel(
              label: failed ? '투어 멈춤' : '투어 진행 중',
              color: failed
                  ? context.appColors.danger
                  : context.appColors.success,
            ),
            title: failed ? '투어를\n이어가지\n못했어요' : tour.name,
            subtitle: failed ? '잠시 뒤에 다시 시도해 주세요' : '로봇을 따라와 주세요',
          ),
          right: Stack(
            fit: StackFit.expand,
            children: [
              tourArt(imageUrl: tour.imageUrl),
              _Progress(state: state),
            ],
          ),
          bottomBar: Row(
            children: [
              Expanded(
                flex: 3,
                child: GmButton(
                  label: failed ? '다시 시도' : '투어 마치기',
                  variant: GmButtonVariant.outline,
                  size: GmButtonSize.large,
                  expanded: true,
                  // 끝났는데 temi가 알리지 못하면 [투어 마치기]로 직접 마친다.
                  onPressed: () => bloc.add(
                    failed
                        ? const TourRetryRequested()
                        : const TourFinishRequested(),
                  ),
                ),
              ),
              const SizedBox(width: GmSideLayout.barGap),
              Expanded(
                flex: 7,
                child: GmButton(
                  label: '투어 중지',
                  variant: GmButtonVariant.danger,
                  size: GmButtonSize.large,
                  expanded: true,
                  onPressed: () => _confirmStop(context, bloc),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 진행 상황: 사진 아래에 몇 단계째인지와 진행 막대를 얹는다.
class _Progress extends StatelessWidget {
  const _Progress({required this.state});

  final TourState state;

  static const _barHeight = 10.0;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final total = state.totalSteps;

    return Semantics(
      label: total > 0 ? '$total단계 중 ${state.step}단계' : '투어 진행 중',
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(40, 56, 40, 40),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, AppColors.photoScrim],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                total > 0 ? '${state.step} / $total 단계' : '준비하고 있어요',
                style: text.headlineMedium?.copyWith(color: AppColors.onPhoto),
              ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: state.progress),
                  duration: AppDuration.slow,
                  curve: Curves.easeInOut,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: _barHeight,
                    color: AppColors.primary,
                    backgroundColor: Colors.white24,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [투어 중지]를 모르고 눌렀을 때를 위해 한 번 더 묻는다.
Future<void> _confirmStop(BuildContext context, TourBloc bloc) async {
  final stop = await showGmConfirmDialog(
    context,
    title: '투어를 멈출까요?',
    message: '처음 화면으로 돌아가요',
    confirmLabel: '투어 중지',
  );
  if (stop) bloc.add(const TourStopRequested());
}
