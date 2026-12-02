import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import 'bloc/tour_detail_cubit.dart';
import 'tour_widgets.dart';

/// 학교 투어 - 코스 확인. 코스 소개를 보여 주고 투어를 시작한다.
class TourConfirmPage extends StatelessWidget {
  const TourConfirmPage({super.key});

  /// 버튼 줄의 [다른 코스] : [투어 시작] 너비 비율 (장소 확인과 같다).
  static const _backFlex = 3;
  static const _startFlex = 7;

  @override
  Widget build(BuildContext context) {
    // 코스를 읽고, 기다렸다가 투어 시작·다른 코스를 안내한다.
    return VoiceGuideScope(
      onCommand: (context, command) {
        final tour = context.read<TourDetailCubit>().state.tour;
        if (tour == null) return;
        if (command == VoiceScripts.startCommand) {
          context.push(AppRoutes.tourRun(tour.key));
        } else if (command == VoiceScripts.cancelCommand) {
          _back(context);
        }
      },
      child: BlocListener<TourDetailCubit, TourDetailState>(
        listenWhen: (a, b) => a.isLoading && !b.isLoading,
        listener: (context, state) {
          final tour = state.tour;
          if (tour == null) return;
          context.read<VoiceGuideCubit>().start(VoiceScripts.tourConfirm(tour));
        },
        child: _content(),
      ),
    );
  }

  static void _back(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppRoutes.tourSelect);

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

        void back() => _back(context);

        return GmSplitLayout(
          hero: GmHeroPanel(
            top: GmHeroBackButton(onPressed: back),
            overline: '학교 투어',
            title: tour.name,
            subtitle: '이 코스로 둘러볼까요?',
            footer: GmStatRow(
              stats: [GmStat(value: '${tour.stepCount}단계', label: '코스 구성')],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Intro(
                  description: tour.description,
                  imageUrl: tour.imageUrl,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    flex: _backFlex,
                    child: GmButton(
                      label: '다른 코스',
                      variant: GmButtonVariant.outline,
                      size: GmButtonSize.large,
                      expanded: true,
                      onPressed: back,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: _startFlex,
                    child: GmButton(
                      label: '투어 시작',
                      size: GmButtonSize.large,
                      expanded: true,
                      onPressed: () =>
                          context.push(AppRoutes.tourRun(tour.key)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 그림 자리와 코스 소개 카드.
class _Intro extends StatelessWidget {
  const _Intro({required this.description, this.imageUrl});

  final String description;
  final String? imageUrl;

  static const _imageShare = 0.55;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: ColoredBox(
        color: context.colors.surface,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: constraints.maxHeight * _imageShare,
                child: tourArt(imageUrl: imageUrl),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Text(
                    description.isEmpty ? '로봇과 함께 학교를 둘러봐요' : description,
                    style: text.bodyLarge,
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
