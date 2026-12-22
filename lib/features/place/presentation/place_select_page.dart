import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../../core/robot/robot_sequence.dart';
import 'bloc/place_select_cubit.dart';
import 'bloc/place_select_state.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';

/// 길 찾기 - 장소 선택. 설정에서 고른 지역의 "이동" 시퀀스를 사진 카드로 보여 주고 검색으로 찾는다.
///
/// 들어오면 '길 찾기. 어디로 갈까요?'를 읽고, 누르지 않으면 장소 목록을 물어볼
/// 수 있다고 안내한다. 장소 이름을 말하면 그 장소 확인으로 간다.
class PlaceSelectPage extends StatelessWidget {
  const PlaceSelectPage({super.key});

  static const _columns = 3;
  static const _columnGap = 24.0;
  static const _rowGap = 32.0;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlaceSelectCubit>();

    return VoiceGuideScope(
      onCommand: (context, command) {
        if (command == VoiceScripts.listCommand) {
          context.read<VoiceGuideCubit>().say(
            VoiceScripts.placeList(cubit.state.visiblePlaces),
          );
        } else if (command.startsWith(VoiceScripts.placePrefix)) {
          final key = command.substring(VoiceScripts.placePrefix.length);
          context.push(AppRoutes.placeConfirm(key));
        }
      },
      child: BlocListener<PlaceSelectCubit, PlaceSelectState>(
        listenWhen: (a, b) => a.isLoading && !b.isLoading,
        listener: (context, state) => context.read<VoiceGuideCubit>().start(
          VoiceScripts.placeSelect(state.places),
        ),
        child: _scaffold(context, cubit),
      ),
    );
  }

  Widget _scaffold(BuildContext context, PlaceSelectCubit cubit) {
    return GmHeaderScreen(
      title: '어디로 갈까요?',
      onBack: () => context.go(AppRoutes.home),
      actions: [GmSearchField(hintText: '장소 이름으로 찾기', onChanged: cubit.search)],
      child: BlocBuilder<PlaceSelectCubit, PlaceSelectState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final places = state.visiblePlaces;
          if (places.isEmpty) {
            return GmEmptyState(
              icon: Icons.search_off_rounded,
              title: state.places.isEmpty ? '안내할 수 있는 장소가 없어요' : '찾는 장소가 없어요',
              message: state.places.isEmpty
                  ? '센터에서 "$placeSequenceTag" 시퀀스를 만들거나, 설정에서 지역을 바꿔 보세요'
                  : '다른 이름으로 찾아보세요',
              action: state.places.isEmpty
                  ? GmButton(
                      label: '다시 불러오기',
                      icon: Icons.refresh_rounded,
                      variant: GmButtonVariant.outline,
                      onPressed: cubit.load,
                    )
                  : null,
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.only(bottom: AppSpacing.screenVertical),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: _columns,
              mainAxisSpacing: _rowGap,
              crossAxisSpacing: _columnGap,
              mainAxisExtent: GmPlaceCard.extent,
            ),
            itemCount: places.length,
            itemBuilder: (context, i) {
              final p = places[i];
              return GmPlaceCard(
                name: p.name,
                region: p.regionLabel,
                imageUrl: p.imageUrl,
                onTap: () => context.push(AppRoutes.placeConfirm(p.key)),
              );
            },
          );
        },
      ),
    );
  }
}
