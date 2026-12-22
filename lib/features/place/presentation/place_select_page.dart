import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../../core/robot/robot_sequence.dart';
import '../domain/floor.dart';
import 'bloc/place_select_cubit.dart';
import 'bloc/place_select_state.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';

/// 길 찾기 - 장소 선택. 센터의 "이동" 시퀀스를 검색으로 찾는다.
///
/// 들어오면 '길 찾기. 어디로 갈까요?'를 읽고, 누르지 않으면 장소 목록을 물어볼
/// 수 있다고 안내한다. 장소 이름을 말하면 그 장소 확인으로 간다.
class PlaceSelectPage extends StatelessWidget {
  const PlaceSelectPage({super.key});

  static const _columns = 3;
  static const _gap = AppSpacing.lg;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlaceSelectCubit>();

    return VoiceGuideScope(
      onCommand: (context, command) {
        if (command == VoiceScripts.listCommand) {
          context.read<VoiceGuideCubit>().say(
            VoiceScripts.placeList(cubit.state.scopedPlaces),
          );
        } else if (command.startsWith(VoiceScripts.placePrefix)) {
          final key = command.substring(VoiceScripts.placePrefix.length);
          context.push(AppRoutes.placeConfirm(key));
        }
      },
      child: BlocListener<PlaceSelectCubit, PlaceSelectState>(
        listenWhen: (a, b) => a.isLoading && !b.isLoading,
        listener: (context, state) => context.read<VoiceGuideCubit>().start(
          VoiceScripts.placeSelect(state.scopedPlaces),
        ),
        child: _scaffold(context, cubit),
      ),
    );
  }

  Widget _scaffold(BuildContext context, PlaceSelectCubit cubit) {
    return GmScaffold(
      eyebrow: '길 찾기',
      title: '어디로 갈까요?',
      onBack: () => context.go(AppRoutes.home),
      actions: [GmSearchField(hintText: '장소 이름으로 찾기', onChanged: cubit.search)],
      body: BlocBuilder<PlaceSelectCubit, PlaceSelectState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final places = state.visiblePlaces;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Filters(state: state, cubit: cubit),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: places.isEmpty
                    ? GmEmptyState(
                        icon: Icons.search_off_rounded,
                        title: state.places.isEmpty
                            ? '안내할 수 있는 장소가 없어요'
                            : state.scopedPlaces.isEmpty
                            ? '${state.area.label}에는 안내할 장소가 없어요'
                            : '찾는 장소가 없어요',
                        message: state.places.isEmpty
                            ? '센터에서 "$placeSequenceTag" 시퀀스를 만들면 여기에 나와요'
                            : state.scopedPlaces.isEmpty
                            ? '${state.area == PlaceArea.indoor ? PlaceArea.outdoor.label : PlaceArea.indoor.label}을 골라 보세요'
                            : '다른 이름으로 찾아보세요',
                        action: state.places.isEmpty
                            ? GmButton(
                                label: '다시 불러오기',
                                icon: Icons.refresh_rounded,
                                variant: GmButtonVariant.outline,
                                onPressed: cubit.load,
                              )
                            : null,
                      )
                    // 사진 비율(16:10)을 지키도록 칸 높이를 너비에서 계산한다.
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth =
                              (constraints.maxWidth - _gap * (_columns - 1)) /
                              _columns;
                          return GridView.builder(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: _columns,
                                  mainAxisSpacing: _gap,
                                  crossAxisSpacing: _gap,
                                  mainAxisExtent:
                                      cardWidth / GmPlaceCard.photoAspectRatio +
                                      GmPlaceCard.labelExtent,
                                ),
                            itemCount: places.length,
                            itemBuilder: (context, i) {
                              final p = places[i];
                              return GmPlaceCard(
                                name: p.name,
                                meta: p.meta,
                                imageUrl: p.imageUrl,
                                onTap: () =>
                                    context.push(AppRoutes.placeConfirm(p.key)),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 층 칩(왼쪽)과 실내·실외 칩(오른쪽). 고른 것에 있는 장소만 아래 목록에 나온다.
class _Filters extends StatelessWidget {
  const _Filters({required this.state, required this.cubit});

  final PlaceSelectState state;
  final PlaceSelectCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final floor in state.floors) ...[
          GmChoiceChip(
            label: floor.label,
            selected: floor == state.selectedFloor,
            onSelected: (_) => cubit.selectFloor(floor),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        const Spacer(),
        for (final (i, area) in PlaceArea.values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          GmChoiceChip(
            label: area.label,
            selected: area == state.area,
            onSelected: (_) => cubit.selectArea(area),
          ),
        ],
      ],
    );
  }
}
