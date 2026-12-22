import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';

/// 홈 왼쪽 아래의 시각(시:분). 누르면 화면 전체로 커진다 ([HomeClockFocus]).
class HomeClock extends StatelessWidget {
  const HomeClock({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '시계 크게 보기',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => HomeClockFocus.open(context),
        child: _Ticking(
          builder: (now) => Text(
            _hhmm(now),
            style: context.textStyles.displaySmall?.copyWith(
              fontSize: 44,
              height: 48 / 44,
              fontWeight: FontWeight.w400,
              letterSpacing: -44 * 0.03,
              color: context.appColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

/// 화면 전체에 크게 띄운 시계. 뒤쪽 화면은 흐리게 가리고, 오전·오후, 초, 날짜를
/// 함께 보여 준다. 화면을 누르거나 [_autoClose]가 지나면 닫힌다.
class HomeClockFocus extends StatefulWidget {
  const HomeClockFocus({super.key, required this.animation});

  final Animation<double> animation;

  static const _transition = Duration(milliseconds: 450);

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.transparent,
      transitionDuration: _transition,
      reverseTransitionDuration: _transition,
      pageBuilder: (context, animation, _) =>
          HomeClockFocus(animation: animation),
    ),
  );

  @override
  State<HomeClockFocus> createState() => _HomeClockFocusState();
}

class _HomeClockFocusState extends State<HomeClockFocus> {
  /// 키오스크가 시계 화면에 머물러 있지 않도록 저절로 닫는 시간.
  static const _autoClose = Duration(seconds: 30);
  static const _blurSigma = 24.0;
  static const _scrimAlpha = 0.6;
  static const _sideInset = 48.0;
  static const _startScale = 0.94;
  static const _riseOffset = 0.04;

  late final Timer _closeTimer = Timer(_autoClose, _close);

  @override
  void initState() {
    super.initState();
    _closeTimer;
  }

  @override
  void dispose() {
    _closeTimer.cancel();
    super.dispose();
  }

  void _close() {
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    final colors = context.colors;
    final fade = CurvedAnimation(
      parent: widget.animation,
      curve: Curves.easeOut,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _close,
      child: AnimatedBuilder(
        animation: fade,
        builder: (context, child) => BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: _blurSigma * fade.value,
            sigmaY: _blurSigma * fade.value,
          ),
          child: ColoredBox(
            color: colors.surface.withValues(alpha: _scrimAlpha * fade.value),
            child: child,
          ),
        ),
        // 시계는 살짝 작게, 조금 아래에서 시작해 제자리로 떠오르며 나타난다.
        child: Center(
          child: FadeTransition(
            opacity: fade,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, _riseOffset),
                end: Offset.zero,
              ).animate(fade),
              child: ScaleTransition(
                scale: Tween(begin: _startScale, end: 1.0).animate(fade),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Ticking(
                      builder: (now) => Text(
                        now.hour < 12 ? '오전' : '오후',
                        style: text.titleSmall?.copyWith(
                          fontSize: 36,
                          height: 44 / 36,
                          color: semantic.textSecondary,
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth:
                            MediaQuery.sizeOf(context).width - _sideInset * 2,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _Ticking(
                          builder: (now) => Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: _hhmm(now)),
                                // 초는 작지 않게, 옅은 보조 글자색으로 떼어 붙인다.
                                const WidgetSpan(child: SizedBox(width: 48)),
                                TextSpan(
                                  text: _two(now.second),
                                  style: TextStyle(
                                    color: semantic.textSecondary,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                            style: text.displayLarge?.copyWith(
                              fontSize: 232,
                              height: 256 / 232,
                              letterSpacing: -232 * 0.04,
                              color: colors.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _Ticking(
                      builder: (now) => Text(
                        '${now.year}년 ${_date(now)}',
                        style: text.headlineLarge?.copyWith(
                          fontSize: 44,
                          height: 56 / 44,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -44 * 0.025,
                        ),
                      ),
                    ),
                    const SizedBox(height: 64),
                    Text(
                      '화면을 누르면 돌아가요',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: semantic.textSecondary,
                        height: 36 / 26,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1초마다 지금 시각으로 다시 그린다.
class _Ticking extends StatefulWidget {
  const _Ticking({required this.builder});

  final Widget Function(DateTime now) builder;

  @override
  State<_Ticking> createState() => _TickingState();
}

class _TickingState extends State<_Ticking> {
  static const _tick = Duration(seconds: 1);

  late DateTime _now = DateTime.now();
  late final Timer _timer = Timer.periodic(
    _tick,
    (_) => setState(() => _now = DateTime.now()),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_now);
}

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String _two(int n) => n.toString().padLeft(2, '0');

String _hhmm(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

String _date(DateTime t) =>
    '${t.month}월 ${t.day}일 ${_weekdays[t.weekday - 1]}요일';
