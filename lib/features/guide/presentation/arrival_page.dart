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
import 'widgets/keep_all_text.dart';

/// 길 찾기 - 도착. 시퀀스가 도착 멘트와 설명을 이미 들려 주었으므로, 도착을
/// 알리고 장소 설명을 보여 준 뒤 [마침]으로 처음 화면으로 돌아간다.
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
            child: GmSplitLayout(
              hero: GmHeroPanel(
                top: const GmStatusIndicator(
                  label: '안내를 마쳤어요',
                  type: GmStatusType.success,
                  onDark: true,
                ),
                overline: '도착했어요',
                title: place.name,
              ),
              child: _Summary(
                description: place.description,
                onDone: () => context.go(AppRoutes.home),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.description, required this.onDone});

  final String description;
  final VoidCallback onDone;

  static const _messageLineHeight = 1.35;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: KeepAllText(
              description.isEmpty ? '도착했어요' : description,
              alignment: WrapAlignment.center,
              style: text.displaySmall?.copyWith(height: _messageLineHeight),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: GmButton(label: '마침', onPressed: onDone),
        ),
      ],
    );
  }
}
