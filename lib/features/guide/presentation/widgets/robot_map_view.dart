import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system.dart';
import '../../../../core/robot/robot_map.dart';
import '../bloc/robot_map_cubit.dart';

/// 이동 중 지도 카드: 위에 범례, 아래에 temi 지도와 로봇 위치·목적지.
///
/// 지도는 temi 내장 지도를 앱 색으로 가공한 이미지이고, 그 위에 로봇의 현재 위치(방향 포함)와
/// 이름이 [destination]과 맞는 저장 위치를 덧그린다. 지도를 읽지 못하면 안내 글만 보인다.
class RobotMapView extends StatelessWidget {
  const RobotMapView({super.key, required this.destination});

  /// 목적지 이름. 지도에 저장된 위치 이름과 맞으면 그 자리에 표시한다.
  final String destination;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: BlocBuilder<RobotMapCubit, RobotMapState>(
        builder: (context, state) {
          final map = state.map;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('지도', style: text.titleLarge)),
                  _Legend(color: colors.primary, label: '지금 위치'),
                  const SizedBox(width: AppSpacing.lg),
                  _Legend(color: colors.primaryContainer, label: destination),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : map == null
                    ? const _MapUnavailable()
                    : _MapCanvas(
                        map: map,
                        position: state.position,
                        destination: map.locationNamed(destination),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 지도를 못 읽었을 때의 안내.
class _MapUnavailable extends StatelessWidget {
  const _MapUnavailable();

  @override
  Widget build(BuildContext context) {
    return const GmEmptyState(
      icon: Icons.map_outlined,
      title: '지도를 불러오지 못했어요',
      message: '로봇을 따라와 주세요',
    );
  }
}

class _MapCanvas extends StatelessWidget {
  const _MapCanvas({
    required this.map,
    required this.position,
    required this.destination,
  });

  final RobotMap map;
  final RobotPosition? position;
  final RobotMapLocation? destination;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: AspectRatio(
        aspectRatio: map.width / map.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(
              map.png,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
            ),
            CustomPaint(
              painter: _MarkerPainter(
                map: map,
                position: position,
                destination: destination,
                robotColor: colors.primary,
                destinationColor: colors.primaryContainer,
                outlineColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 지도 이미지 위에 로봇과 목적지를 그린다. 마커 크기는 화면 픽셀 기준이라 지도를 키워도 같다.
class _MarkerPainter extends CustomPainter {
  const _MarkerPainter({
    required this.map,
    required this.position,
    required this.destination,
    required this.robotColor,
    required this.destinationColor,
    required this.outlineColor,
  });

  final RobotMap map;
  final RobotPosition? position;
  final RobotMapLocation? destination;
  final Color robotColor;
  final Color destinationColor;
  final Color outlineColor;

  static const _markerRadius = 11.0;
  static const _outlineWidth = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = Offset(size.width / map.width, size.height / map.height);
    Offset toCanvas(double x, double y) {
      final p = map.toImage(x, y);
      return Offset(p.dx * scale.dx, p.dy * scale.dy);
    }

    final dest = destination;
    if (dest != null) {
      final c = toCanvas(dest.x, dest.y);
      canvas
        ..drawCircle(
          c,
          _markerRadius + _outlineWidth,
          Paint()..color = outlineColor,
        )
        ..drawCircle(c, _markerRadius, Paint()..color = destinationColor)
        ..drawCircle(c, _markerRadius / 2.5, Paint()..color = outlineColor);
    }

    final pos = position;
    if (pos != null) {
      final c = toCanvas(pos.x, pos.y);
      // 지도 이미지는 위쪽이 +y라서 화면에서 방향은 y를 뒤집는다.
      final heading = -pos.yaw;
      final tip = c + Offset.fromDirection(heading, _markerRadius * 2.1);
      final left =
          c +
          Offset.fromDirection(heading + math.pi * 0.75, _markerRadius * 1.1);
      final right =
          c +
          Offset.fromDirection(heading - math.pi * 0.75, _markerRadius * 1.1);
      canvas
        ..drawCircle(
          c,
          _markerRadius + _outlineWidth,
          Paint()..color = outlineColor,
        )
        ..drawPath(
          Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo(left.dx, left.dy)
            ..lineTo(right.dx, right.dy)
            ..close(),
          Paint()..color = robotColor,
        )
        ..drawCircle(c, _markerRadius, Paint()..color = robotColor);
    }
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      old.map != map ||
      old.position != position ||
      old.destination != destination ||
      old.robotColor != robotColor;
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  static const _dotSize = 12.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: _dotSize,
          height: _dotSize,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: context.textStyles.bodySmall?.copyWith(
            color: context.appColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
