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

        return GmSplitLayout(
          hero: GmHeroPanel(
            top: GmStatusIndicator(
              label: failed ? '투어 멈춤' : '투어 진행 중',
              type: failed ? GmStatusType.warning : GmStatusType.success,
              onDark: true,
            ),
            overline: '학교 투어',
            title: failed ? '투어를\n이어가지 못했어요' : tour.name,
            subtitle: failed ? '잠시 뒤에 다시 시도해 주세요' : '로봇을 따라와 주세요',
            footer: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (failed)
                  GmButton(
                    label: '다시 시도',
                    icon: Icons.replay_rounded,
                    onPressed: () => bloc.add(const TourRetryRequested()),
                  )
                else
                  // 끝났는데 temi가 알리지 못하면 [투어 마치기]로 직접 마친다.
                  GmButton(
                    label: '투어 마치기',
                    icon: Icons.check_rounded,
                    variant: GmButtonVariant.secondary,
                    onPressed: () => bloc.add(const TourFinishRequested()),
                  ),
                GmButton(
                  label: '투어 중지',
                  icon: Icons.stop_rounded,
                  variant: failed
                      ? GmButtonVariant.outline
                      : GmButtonVariant.danger,
                  onPressed: () => _confirmStop(context, bloc),
                ),
              ],
            ),
          ),
          child: _Progress(state: state, description: tour.description),
        );
      },
    );
  }
}

/// 진행 상황: 몇 단계째인지 크게, 아래에 진행 막대와 코스 소개.
class _Progress extends StatelessWidget {
  const _Progress({required this.state, required this.description});

  final TourState state;
  final String description;

  static const _barHeight = 12.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.appColors;
    final text = context.textStyles;
    final total = state.totalSteps;

    return Semantics(
      label: total > 0 ? '$total단계 중 ${state.step}단계' : '투어 진행 중',
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            total > 0 ? '${state.step} / $total 단계' : '준비하고 있어요',
            textAlign: TextAlign.center,
            style: text.displayMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: state.progress),
              duration: AppDuration.slow,
              curve: Curves.easeInOut,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: _barHeight,
                color: colors.primary,
                backgroundColor: colors.outlineVariant,
              ),
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(
              description,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: semantic.textSecondary),
            ),
          ],
        ],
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
