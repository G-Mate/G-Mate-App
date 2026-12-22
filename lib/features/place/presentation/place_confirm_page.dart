import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import '../domain/place.dart';
import 'bloc/place_detail_cubit.dart';
import 'place_not_found.dart';

/// 길 찾기 - 장소 확인. 고른 장소가 맞는지 큰 사진과 설명으로 보고 안내를 시작한다.
///
/// 왼쪽 패널에 장소 이름과 물음, 오른쪽에 사진(아래쪽에 접을 수 있는 설명), 아래에
/// [다른 곳 고르기]와 [안내 시작] 버튼 줄을 둔다.
class PlaceConfirmPage extends StatelessWidget {
  const PlaceConfirmPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlaceDetailCubit, PlaceDetailState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final place = state.place;
        if (place == null) return const PlaceNotFound();
        return _Content(place: place);
      },
    );
  }
}

class _Content extends StatefulWidget {
  const _Content({required this.place});

  final Place place;

  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState extends State<_Content> {
  /// 버튼 줄의 [다른 곳 고르기] : [안내 시작] 너비 비율.
  static const _backFlex = 3;
  static const _startFlex = 7;

  Place get place => widget.place;

  void _back() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.placeSelect);

  void _start() => context.push(AppRoutes.guiding(place.key), extra: place);

  @override
  void initState() {
    super.initState();
    // '과학실. 이곳으로 안내할까요?'를 읽고, 누르지 않으면 '안내 시작'과 '취소'를
    // 말할 수 있다고 안내한다.
    context.read<VoiceGuideCubit>().start(VoiceScripts.placeConfirm(place));
  }

  @override
  Widget build(BuildContext context) {
    return VoiceGuideScope(
      onCommand: (context, command) => switch (command) {
        VoiceScripts.startCommand => _start(),
        VoiceScripts.cancelCommand => _back(),
        _ => null,
      },
      child: GmSideLayout(
        panel: GmPanel(
          top: GmBackButton(onPressed: _back),
          title: place.name,
          subtitle: '이곳으로 안내할까요?',
        ),
        right: Stack(
          fit: StackFit.expand,
          children: [
            GmPhoto(url: place.imageUrl),
            GmDescriptionOverlay(description: place.description),
          ],
        ),
        bottomBar: Row(
          children: [
            Expanded(
              flex: _backFlex,
              child: GmButton(
                label: '다른 곳 고르기',
                variant: GmButtonVariant.secondary,
                size: GmButtonSize.large,
                expanded: true,
                onPressed: _back,
              ),
            ),
            const SizedBox(width: GmSideLayout.barGap),
            Expanded(
              flex: _startFlex,
              child: GmButton(
                label: '안내 시작',
                size: GmButtonSize.large,
                expanded: true,
                onPressed: _start,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
