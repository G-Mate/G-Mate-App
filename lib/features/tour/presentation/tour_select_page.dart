import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../../core/robot/robot_sequence.dart';
import '../../speech/presentation/bloc/voice_guide_cubit.dart';
import '../../speech/presentation/voice_guide_scope.dart';
import '../../speech/presentation/voice_scripts.dart';
import '../domain/tour.dart';
import 'bloc/tour_select_cubit.dart';

/// 학교 투어 - 코스 선택. 큰 사진 카드를 옆으로 넘기며 고른다.
///
/// 들어오면 묻는 말과 첫 코스를 읽고, 카드를 넘기면 가운데 온 코스를 읽는다.
/// 코스 이름을 말하면 그 코스 확인으로 간다. 오른쪽에 다음 코스가 살짝 보이고
/// 화살표 버튼과 점이 옆으로 넘길 수 있음을 알려 준다.
class TourSelectPage extends StatelessWidget {
  const TourSelectPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TourSelectCubit>();
    return VoiceGuideScope(
      onCommand: (context, command) {
        final tours = cubit.state.tours;
        if (command == VoiceScripts.listCommand) {
          context.read<VoiceGuideCubit>().say(VoiceScripts.tourList(tours));
        } else if (command.startsWith(VoiceScripts.tourPrefix)) {
          final key = command.substring(VoiceScripts.tourPrefix.length);
          context.push(AppRoutes.tourConfirm(key));
        }
      },
      child: BlocListener<TourSelectCubit, TourSelectState>(
        listenWhen: (a, b) => a.isLoading && !b.isLoading,
        listener: (context, state) {
          final tours = state.tours;
          context.read<VoiceGuideCubit>().start(
            VoiceScripts.tourSelect(tours, tours.firstOrNull),
          );
        },
        child: GmHeaderScreen(
          title: '어떤 코스로 둘러볼까요?',
          onBack: () => context.go(AppRoutes.home),
          // 카드가 화면 끝까지 펼쳐져야 다음 코스가 살짝 보인다.
          contentPadding: EdgeInsets.zero,
          child: BlocBuilder<TourSelectCubit, TourSelectState>(
            builder: (context, state) {
              if (state.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.tours.isEmpty) {
                return GmEmptyState(
                  icon: Icons.flag_outlined,
                  title: '준비된 코스가 없어요',
                  message: '센터에서 "$tourSequenceTag" 시퀀스를 만들거나, 설정에서 지역을 바꿔 보세요',
                  action: GmButton(
                    label: '다시 불러오기',
                    icon: Icons.refresh_rounded,
                    variant: GmButtonVariant.outline,
                    onPressed: context.read<TourSelectCubit>().load,
                  ),
                );
              }
              return _TourCarousel(
                tours: state.tours,
                onCenterChanged: (tour) => context.read<VoiceGuideCubit>().say(
                  VoiceScripts.tourCard(tour),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 옆으로 넘기는 코스 카드. 가운데 카드는 또렷하게, 옆 카드는 반투명하게 보인다.
/// 옆 카드를 누르면 가운데로 옮겨 오고, 가운데 카드를 누르면 코스 확인으로 간다.
class _TourCarousel extends StatefulWidget {
  const _TourCarousel({required this.tours, required this.onCenterChanged});

  final List<Tour> tours;

  /// 방문객이 넘겨 가운데 코스가 바뀌면 그 코스를 알린다.
  final ValueChanged<Tour> onCenterChanged;

  @override
  State<_TourCarousel> createState() => _TourCarouselState();
}

class _TourCarouselState extends State<_TourCarousel> {
  /// 카드 너비 880, 카드 사이 24 (1280 기준 한 칸 904).
  static const _cardWidth = 880.0;
  static const _cardGap = 24.0;
  static const _photoHeight = 480.0;
  static const _sideOpacity = 0.5;
  static const _move = Duration(milliseconds: 420);
  static const _arrowSize = 72.0;

  int _current = 0;
  late final _controller = PageController(
    viewportFraction: (_cardWidth + _cardGap) / 1280,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _page {
    if (_controller.hasClients && _controller.position.haveDimensions) {
      return _controller.page ?? _current.toDouble();
    }
    return _current.toDouble();
  }

  void _goTo(int index) => _controller.animateToPage(
    index,
    duration: _move,
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final tours = widget.tours;
    final semantic = context.appColors;
    final hasNext = _current < tours.length - 1;
    return Stack(
      children: [
        Positioned.fill(
          bottom: 72,
          child: PageView.builder(
            controller: _controller,
            itemCount: tours.length,
            onPageChanged: (i) {
              setState(() => _current = i);
              widget.onCenterChanged(tours[i]);
            },
            itemBuilder: (context, i) => AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final d = (_page - i).abs().clamp(0.0, 1.0);
                return Opacity(
                  opacity: 1 - (1 - _sideOpacity) * d,
                  child: child,
                );
              },
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _cardGap / 2),
                  child: _TourCard(
                    tour: tours[i],
                    showCount: i == _current,
                    onTap: i == _current
                        ? () =>
                              context.push(AppRoutes.tourConfirm(tours[i].key))
                        : () => _goTo(i),
                  ),
                ),
              ),
            ),
          ),
        ),
        // 다음 코스가 있다는 표시: 다음 카드 위의 둥근 화살표.
        if (hasNext)
          Positioned(
            right: 52,
            top: 340 - GmHeaderScreen.contentTop,
            child: Semantics(
              button: true,
              label: '다음 투어',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _goTo(_current + 1),
                child: Container(
                  width: _arrowSize,
                  height: _arrowSize,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.7),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        // 몇 번째 코스인지 알려 주는 점.
        if (tours.length > 1)
          Positioned(
            left: 0,
            right: 0,
            bottom: 36,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < tours.length; i++)
                  GestureDetector(
                    onTap: () => _goTo(i),
                    child: AnimatedContainer(
                      duration: AppDuration.slow,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      width: i == _current ? 36 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: i == _current
                            ? AppColors.primary
                            : semantic.textDisabled,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 코스 카드: 큰 사진 + 코스 이름 + 장소 수.
class _TourCard extends StatelessWidget {
  const _TourCard({
    required this.tour,
    required this.showCount,
    required this.onTap,
  });

  final Tour tour;

  /// 가운데 카드만 장소 수를 보인다.
  final bool showCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final text = context.textStyles;
    final count = tour.placeCountLabel;
    return Semantics(
      button: true,
      label: [tour.name, ?count].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: _TourCarouselState._cardWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: _TourCarouselState._photoHeight,
                  child: GmPhoto(url: tour.imageUrl),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      tour.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.displaySmall,
                    ),
                  ),
                  if (showCount && count != null) ...[
                    const SizedBox(width: 20),
                    Text(
                      count,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
