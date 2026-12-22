import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import '../domain/tour.dart';
import 'bloc/tour_detail_cubit.dart';
import 'tour_widgets.dart';

/// 학교 투어 - 코스 확인. 장소 확인과 같은 구성이다. 큰 사진 위에 코스 설명을 얹고,
/// 왼쪽의 [장소 N곳]을 누르면 들르는 장소가 차례로 펼쳐진다.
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
        return _TourConfirmContent(
          tour: tour,
          onBack: () => _back(context),
          onStart: () => context.push(AppRoutes.tourRun(tour.key)),
        );
      },
    );
  }
}

class _TourConfirmContent extends StatefulWidget {
  const _TourConfirmContent({
    required this.tour,
    required this.onBack,
    required this.onStart,
  });

  final Tour tour;
  final VoidCallback onBack;
  final VoidCallback onStart;

  @override
  State<_TourConfirmContent> createState() => _TourConfirmContentState();
}

class _TourConfirmContentState extends State<_TourConfirmContent> {
  /// 투어 이름 글자 크기 (장소 이름보다 한 단계 작다).
  static const _titleSize = 76.0;

  /// 처음에는 접혀 있다.
  bool _listOpen = false;

  @override
  Widget build(BuildContext context) {
    final tour = widget.tour;
    final text = context.textStyles;
    final count = tour.placeCountLabel;
    return GmSideLayout(
      panel: GmPanel(
        top: GmBackButton(onPressed: widget.onBack),
        title: tour.name,
        titleStyle: text.displayLarge?.copyWith(
          fontSize: _titleSize,
          letterSpacing: -_titleSize * 0.035,
        ),
        subtitle: '이 코스로 둘러볼까요?',
        // 장소 목록이 없는 투어는 버튼과 개수를 숨긴다.
        extra: count == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 20),
                child: _PlacesButton(
                  label: count,
                  open: _listOpen,
                  onPressed: () => setState(() => _listOpen = !_listOpen),
                ),
              ),
        // 목록은 버튼 아래부터 패널 아래 끝까지 채우고, 넘치면 그 안에서만 스크롤한다.
        below: count == null
            ? const SizedBox.shrink()
            : _listOpen
            ? _PlaceList(names: tour.placeNames)
            : const SizedBox.shrink(),
      ),
      right: Stack(
        fit: StackFit.expand,
        children: [
          tourArt(imageUrl: tour.imageUrl),
          GmDescriptionOverlay(description: tour.description),
        ],
      ),
      bottomBar: Row(
        children: [
          Expanded(
            flex: TourConfirmPage._backFlex,
            child: GmButton(
              label: '다른 코스',
              variant: GmButtonVariant.secondary,
              size: GmButtonSize.large,
              expanded: true,
              onPressed: widget.onBack,
            ),
          ),
          const SizedBox(width: GmSideLayout.barGap),
          Expanded(
            flex: TourConfirmPage._startFlex,
            child: GmButton(
              label: '투어 시작',
              size: GmButtonSize.large,
              expanded: true,
              onPressed: widget.onStart,
            ),
          ),
        ],
      ),
    );
  }
}

/// [장소 5곳] 버튼. 누르면 장소 목록이 펼쳐지고 다시 누르면 접힌다.
class _PlacesButton extends StatelessWidget {
  const _PlacesButton({
    required this.label,
    required this.open,
    required this.onPressed,
  });

  final String label;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      expanded: open,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          height: 64,
          padding: const EdgeInsets.fromLTRB(22, 0, 18, 0),
          decoration: BoxDecoration(
            color: context.appColors.fill,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: context.textStyles.titleMedium),
              const SizedBox(width: 10),
              Icon(
                open
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 26,
                color: colors.onSurface,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 들르는 장소 목록(1, 2, 3 …). 줄 사이는 선으로 나눈다.
class _PlaceList extends StatelessWidget {
  const _PlaceList({required this.names});

  final List<String> names;

  static const _rowHeight = 60.0;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final text = context.textStyles;
    return ListView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: AppSpacing.panelPadding),
      itemCount: names.length,
      itemExtent: _rowHeight,
      itemBuilder: (context, i) => DecoratedBox(
        decoration: BoxDecoration(
          border: i == 0 ? null : Border(top: BorderSide(color: semantic.line)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(
                '${i + 1}',
                style: text.bodyLarge?.copyWith(
                  color: semantic.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Expanded(
              child: Text(
                names[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
