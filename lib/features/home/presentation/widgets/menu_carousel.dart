import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';

/// 홈 메뉴 한 칸.
class HomeMenuItem {
  const HomeMenuItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  String get semanticLabel => '$title. $description';
}

/// 홈 메뉴를 위아래로 밀어 넘기는 끝없는 목록.
///
/// 디자인(1280x800 기준): 자리는 위 200, 가운데 400, 아래 200이고, 면(`AppColorsExt.fill`)은
/// 가운데에 고정된 채 글자와 아이콘만 지나간다. 한 칸은 300 밀기이고, 손을 떼면
/// 가까운 칸에 [snapDuration] 동안 ease-out으로 멈춘다. [snapDistance] 이상 밀었거나
/// [flingVelocity] 이상으로 튕기면 다음 칸이고 한 번에 한 칸만 넘어간다. 가운데로 올수록
/// 글자·아이콘이 커지고 색이 진해지며 설명은 절반을 지나면서 나타난다.
///
/// 다른 화면 높이에서는 2:4:2 비율을 지키려고 모든 세로 길이와 글자 크기를
/// `높이 / 800`으로 줄이거나 늘린다(글자는 줄이기만 한다).
///
/// 어느 줄이든 밀지 않고 누르면 가운데로 옮기지 않고 바로 그 메뉴를 연다.
/// [dragSlop]보다 많이 움직이면 밀기로 본다.
/// 처음 위치는 [initialIndex]이고, 이 화면으로 다시 돌아오거나 [idleReset] 동안 조작이 없으면
/// 그 위치로 되돌린다.
class MenuCarousel extends StatefulWidget {
  const MenuCarousel({
    super.key,
    required this.items,
    this.initialIndex = 1,
    this.idleReset = defaultIdleReset,
  }) : assert(items.length > 0);

  final List<HomeMenuItem> items;

  /// 처음과 되돌릴 때 가운데에 오는 메뉴 번호.
  final int initialIndex;

  /// 조작이 없으면 [initialIndex]로 되돌리는 시간.
  final Duration idleReset;

  /// 디자인 기준 높이.
  static const designHeight = 800.0;

  /// 한 칸을 넘기는 데 미는 거리(디자인 기준).
  static const stepDistance = 300.0;

  /// 이 거리 이상 움직이면 누름이 아니라 밀기로 본다.
  static const dragSlop = 12.0;

  /// 이 거리(디자인 기준 60) 이상 밀고 놓으면 다음 칸으로 간다.
  static const snapDistance = 60.0;

  /// 이 속도(px/초) 이상으로 튕기면 거리가 짧아도 다음 칸으로 간다.
  static const flingVelocity = 700.0;

  /// 놓은 뒤 칸에 멈추기까지 걸리는 시간.
  static const snapDuration = Duration(milliseconds: 300);

  /// 조작이 없으면 처음 위치로 되돌리는 기본 시간.
  static const defaultIdleReset = Duration(seconds: 30);

  @override
  State<MenuCarousel> createState() => _MenuCarouselState();
}

class _MenuCarouselState extends State<MenuCarousel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  /// 가운데에 온 메뉴 번호(소수). 끝없이 이어져서 범위가 없다.
  late double _pos;
  double _animFrom = 0;
  double _animTo = 0;

  Timer? _idle;
  bool _wasCurrent = true;

  // 누르는 중인 손가락.
  int? _pointer;
  double _startY = 0;
  double _startPos = 0;
  bool _dragged = false;
  double _scale = 1;
  VelocityTracker? _velocity;

  int get _count => widget.items.length;

  @override
  void initState() {
    super.initState();
    _pos = widget.initialIndex.toDouble();
    _anim =
        AnimationController(vsync: this, duration: MenuCarousel.snapDuration)
          ..addListener(() {
            final t = Curves.easeOutCubic.transform(_anim.value);
            setState(() => _pos = _animFrom + (_animTo - _animFrom) * t);
          });
    _restartIdle();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 다른 화면이 위에 덮였다가 닫혀 이 화면이 다시 맨 위가 되면 처음 위치로 되돌린다.
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (isCurrent && !_wasCurrent) {
      _anim.stop();
      _pos = widget.initialIndex.toDouble();
      _restartIdle();
    }
    _wasCurrent = isCurrent;
  }

  @override
  void dispose() {
    _idle?.cancel();
    _anim.dispose();
    super.dispose();
  }

  void _restartIdle() {
    _idle?.cancel();
    _idle = Timer(widget.idleReset, _resetToInitial);
  }

  void _resetToInitial() {
    if (!mounted || _pointer != null) return;
    final base = _pos.round();
    // 가장 가까운 처음 위치로(끝없이 이어지므로 3칸 돌아가지 않는다).
    var diff = (widget.initialIndex - base) % _count;
    if (diff > _count / 2) diff -= _count;
    if (diff < -_count / 2) diff += _count;
    final target = base + diff;
    if ((_pos - target).abs() < 1e-6) return;
    _snapTo(target.toDouble());
  }

  void _snapTo(double to) {
    _anim.stop();
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _pos = to);
      return;
    }
    _animFrom = _pos;
    _animTo = to;
    _anim.forward(from: 0);
  }

  // ── 손가락 ──

  void _onDown(PointerDownEvent e) {
    if (_pointer != null) return;
    _restartIdle();
    _anim.stop();
    _pointer = e.pointer;
    _startY = e.position.dy;
    _startPos = _pos;
    _dragged = false;
    _velocity = VelocityTracker.withKind(e.kind)
      ..addPosition(e.timeStamp, e.position);
  }

  void _onMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    _restartIdle();
    _velocity?.addPosition(e.timeStamp, e.position);
    final dy = (e.position.dy - _startY) / _scale;
    if (!_dragged && dy.abs() < MenuCarousel.dragSlop) return;
    _dragged = true;
    final step = MenuCarousel.stepDistance;
    setState(() => _pos = _startPos - dy.clamp(-step, step) / step);
  }

  void _onUp(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    _restartIdle();
    if (!_dragged) {
      _tap(e.localPosition.dy);
      return;
    }
    _velocity?.addPosition(e.timeStamp, e.position);
    final vy = _velocity?.getVelocity().pixelsPerSecond.dy ?? 0;
    final base = _startPos.round();
    final d = _pos - base;
    final snapAt = MenuCarousel.snapDistance / MenuCarousel.stepDistance;
    var move = 0;
    if (d.abs() > snapAt) {
      move = d.sign.toInt();
    } else if (vy.abs() >= MenuCarousel.flingVelocity) {
      // 손가락이 위로 튕기면(vy < 0) 다음 칸.
      move = vy < 0 ? 1 : -1;
    }
    _snapTo((base + move).toDouble());
  }

  void _onCancel(PointerCancelEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    _restartIdle();
    _snapTo(_startPos.round().toDouble());
  }

  void _onSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || e.scrollDelta.dy.abs() < 4) return;
    _restartIdle();
    if (_anim.isAnimating) return;
    _snapTo(_pos.round() + e.scrollDelta.dy.sign);
  }

  /// 화면 높이 [y]에서 누른 줄을 찾아 연다. 줄이 겹치면 가운데에 가까운 줄이 이긴다.
  void _tap(double y) {
    final k = _scale;
    int? hit;
    var best = double.infinity;
    for (var i = 0; i < _count; i++) {
      final row = _RowGeometry.of(i, _pos, _count, k, _height);
      if (y < row.top || y > row.top + row.height) continue;
      final dist = (y - (row.top + row.height / 2)).abs();
      if (dist < best) {
        best = dist;
        hit = i;
      }
    }
    if (hit != null) widget.items[hit].onTap();
  }

  double _height = MenuCarousel.designHeight;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return LayoutBuilder(
      builder: (context, constraints) {
        _height = constraints.maxHeight;
        _scale = _height / MenuCarousel.designHeight;
        // 글자는 화면이 작으면 줄이고, 커도 늘리지 않는다.
        final font = math.min(1.0, _scale);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: _onUp,
          onPointerCancel: _onCancel,
          onPointerSignal: _onSignal,
          child: ClipRect(
            child: Stack(
              children: [
                // 가운데에 고정된 면.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 200 * _scale,
                  height: 400 * _scale,
                  child: ColoredBox(color: semantic.fill),
                ),
                for (var i = 0; i < _count; i++) _row(context, i, _scale, font),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, int i, double k, double font) {
    final item = widget.items[i];
    final g = _RowGeometry.of(i, _pos, _count, k, _height);
    final semantic = context.appColors;
    final text = context.textStyles;
    final color = Color.lerp(
      semantic.textSecondary,
      context.colors.onSurface,
      g.near,
    )!;
    return Positioned(
      left: 0,
      right: 0,
      top: g.top,
      height: g.height,
      // 누름은 위의 Listener가 처리한다. 화면 읽기에는 버튼으로 읽힌다.
      child: Semantics(
        button: true,
        label: item.semanticLabel,
        onTap: item.onTap,
        excludeSemantics: true,
        child: IgnorePointer(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 56,
                right: 64 + 104 * font,
                top: g.height / 2 - 55 * font - 23.5 * font * g.near,
                height: 110 * font,
                child: Transform.scale(
                  scale: 0.5 + 0.5 * g.near,
                  alignment: Alignment.centerLeft,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      item.title,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: text.displayLarge?.copyWith(
                        fontSize: 88 * font,
                        height: 110 / 88,
                        fontWeight: g.near > 0.5
                            ? FontWeight.w600
                            : FontWeight.w500,
                        letterSpacing: -88 * font * 0.025,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 56,
                right: 64,
                top: g.height / 2 + 43 * font,
                child: Opacity(
                  opacity: math.max(0, g.near * 2 - 1),
                  child: Text(
                    item.description,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: text.bodyLarge?.copyWith(
                      fontSize: 28 * font,
                      height: 35 / 28,
                      letterSpacing: -28 * font * 0.025,
                      color: semantic.textSecondary,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 64,
                top: g.height / 2 - 52 * font,
                child: Transform.scale(
                  scale: (40 + 64 * g.near) / 104,
                  alignment: Alignment.centerRight,
                  child: Icon(item.icon, size: 104 * font, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 메뉴 한 줄의 지금 자리: 가운데에서 떨어진 칸 수와, 그에 따른 위치·높이.
class _RowGeometry {
  _RowGeometry._(this.d, this.near, this.top, this.height);

  factory _RowGeometry.of(int i, double pos, int count, double k, double h) {
    var d = ((i - pos) % count + count) % count;
    if (d > count / 2) d -= count;
    final near = math.max(0.0, 1 - d.abs());
    final height = (200 + 200 * near) * k;
    final top = h / 2 + d * MenuCarousel.stepDistance * k - height / 2;
    return _RowGeometry._(d, near, top, height);
  }

  /// 가운데에서 떨어진 칸 수(소수, 위쪽이 음수).
  final double d;

  /// 가운데에 가까운 정도: 가운데 1, 위아래 줄 0.
  final double near;
  final double top;
  final double height;
}
