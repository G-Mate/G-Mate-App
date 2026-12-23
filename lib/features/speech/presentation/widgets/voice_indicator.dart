import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system.dart';
import '../bloc/voice_guide_cubit.dart';
import '../bloc/voice_guide_state.dart';

/// 화면 오른쪽 위 가장자리에 두는 음성 표시.
///
/// temi가 듣는 중이면 초록 막대 세 개가 움직이는 동그라미를 켜고, 명령을
/// 알아들으면 그 동그라미가 왼쪽으로 늘어나 알아들은 말을 감싸는 말풍선이
/// 된다. 그 밖에는 아무것도 보이지 않는다. 눌러도 아래 화면이 받는다.
class VoiceIndicator extends StatelessWidget {
  const VoiceIndicator({super.key});

  /// 동그라미 지름이자 말풍선 높이.
  static const size = 56.0;

  /// 화면 위·오른쪽 가장자리에서 떨어진 거리.
  static const edgeInset = 12.0;

  static const barWidth = 5.0;
  static const barHeight = 26.0;
  static const barGap = 5.0;
  static const _barRadius = 3.0;

  /// 막대가 한 번 오르내리는 시간과 막대마다 엇갈리는 시간.
  static const barPeriod = Duration(milliseconds: 900);
  static const _barStagger = 0.18 / 0.9;

  /// 움직임을 끈 기기에서 멈춰 보이는 막대 높이.
  static const reducedHeights = [14.0, 26.0, 14.0];

  static const _minBarFactor = 0.35;

  static const _bubblePadding = EdgeInsets.only(left: 24, right: 20);
  static const _bubbleGap = 12.0;
  static const _checkSize = 26.0;

  static const listeningLabel = '듣고 있어요';

  @override
  Widget build(BuildContext context) {
    // 상태 표시줄이 보이는 기기에서도 가려지지 않게 그 아래에 둔다.
    final safe = MediaQuery.paddingOf(context);
    return Positioned(
      top: safe.top + edgeInset,
      right: safe.right + edgeInset,
      child: IgnorePointer(
        child: BlocBuilder<VoiceGuideCubit, VoiceGuideState>(
          buildWhen: (a, b) =>
              a.micOn != b.micOn ||
              a.phase != b.phase ||
              a.recognized != b.recognized,
          builder: (context, state) {
            final recognized = state.phase == VoicePhase.recognized;
            // 알아들은 말을 보여 주는 동안은 temi가 듣기를 마쳐도 말풍선을 둔다.
            final visible = recognized || state.micOn;
            return AnimatedSwitcher(
              duration: AppDuration.normal,
              child: visible
                  ? _Bubble(text: recognized ? state.recognized : null)
                  : const SizedBox.shrink(),
            );
          },
        ),
      ),
    );
  }
}

class _IndicatorColors {
  const _IndicatorColors({
    required this.background,
    required this.border,
    required this.text,
    required this.accent,
  });

  factory _IndicatorColors.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark
        ? const _IndicatorColors(
            background: Color(0xFF1D1E21),
            border: Color(0x2EFFFFFF),
            text: Color(0xFFF2F2F3),
            accent: Color(0xFF2FBF71),
          )
        : const _IndicatorColors(
            background: Color(0xFFFFFFFF),
            border: Color(0xFFDFE0E3),
            text: Color(0xFF171A20),
            accent: Color(0xFF1E8A50),
          );
  }

  final Color background;
  final Color border;
  final Color text;
  final Color accent;
}

/// [text]가 없으면 동그라미, 있으면 그 말을 감싼 말풍선.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});

  final String? text;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    final colors = _IndicatorColors.of(context);
    final content = text == null
        ? Semantics(
            key: const ValueKey('listening'),
            label: VoiceIndicator.listeningLabel,
            child: SizedBox(
              width: VoiceIndicator.size,
              child: Center(child: _Bars(color: colors.accent)),
            ),
          )
        : Padding(
            key: ValueKey(text),
            padding: VoiceIndicator._bubblePadding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                    height: 1.2,
                  ),
                ),
                const SizedBox(width: VoiceIndicator._bubbleGap),
                Icon(
                  Icons.check_rounded,
                  size: VoiceIndicator._checkSize,
                  color: colors.accent,
                ),
              ],
            ),
          );

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.background,
        shape: StadiumBorder(side: BorderSide(color: colors.border)),
      ),
      child: SizedBox(
        height: VoiceIndicator.size,
        child: AnimatedSize(
          duration: AppDuration.normal,
          curve: Curves.easeOutCubic,
          alignment: Alignment.centerRight,
          child: AnimatedSwitcher(
            duration: AppDuration.fast,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerRight,
              children: [...previous, ?current],
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// 듣는 중임을 보여 주는 초록 막대 세 개. 실제 소리 크기와는 이어지지 않는다.
class _Bars extends StatefulWidget {
  const _Bars({required this.color});

  final Color color;

  @override
  State<_Bars> createState() => _BarsState();
}

class _BarsState extends State<_Bars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: VoiceIndicator.barPeriod,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 애니메이션 끄기 설정이면 멈추고, 아니면 계속 반복한다.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _height(int index, double t) {
    final wave =
        0.5 +
        0.5 * math.sin(2 * math.pi * (t - index * VoiceIndicator._barStagger));
    const min = VoiceIndicator._minBarFactor;
    return VoiceIndicator.barHeight * (min + (1 - min) * wave);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => SizedBox(
        height: VoiceIndicator.barHeight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: VoiceIndicator.barGap),
              Container(
                key: ValueKey('voice-bar-$i'),
                width: VoiceIndicator.barWidth,
                height: reduced
                    ? VoiceIndicator.reducedHeights[i]
                    : _height(i, _controller.value),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(
                    VoiceIndicator._barRadius,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
