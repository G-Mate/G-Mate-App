import 'dart:typed_data';
import 'dart:ui';

import 'package:equatable/equatable.dart';

/// temi 지도에 저장된 위치 하나 (예: 교장실 앞). 좌표는 미터이다.
class RobotMapLocation extends Equatable {
  const RobotMapLocation({
    required this.name,
    required this.x,
    required this.y,
  });

  final String name;
  final double x;
  final double y;

  @override
  List<Object?> get props => [name, x, y];
}

/// temi 내장 지도를 가공한 이미지와, 로봇 좌표(m)를 이미지 픽셀로 바꾸는 데 필요한 값.
///
/// 이미지는 통행 가능한 곳이 흰색, 벽이 남색, 탐색하지 않은 곳이 투명이고
/// 탐색한 영역만 잘려 있으며 위쪽이 지도 위쪽이다.
class RobotMap extends Equatable {
  const RobotMap({
    required this.png,
    required this.width,
    required this.height,
    required this.resolution,
    required this.originX,
    required this.originY,
    required this.cropLeft,
    required this.topRow,
    this.a = 1,
    this.b = 0,
    this.tx = 0,
    this.c = 0,
    this.d = 1,
    this.ty = 0,
    this.locations = const [],
  });

  /// 채널로 받은 Map(`png`, `width`, `height`, `resolution`, `originX`, `originY`,
  /// `cropLeft`, `topRow`, `locations`)에서 만든다.
  factory RobotMap.fromMap(Map<Object?, Object?> map) => RobotMap(
    png: map['png']! as Uint8List,
    width: map['width']! as int,
    height: map['height']! as int,
    resolution: (map['resolution']! as num).toDouble(),
    originX: (map['originX']! as num).toDouble(),
    originY: (map['originY']! as num).toDouble(),
    cropLeft: map['cropLeft']! as int,
    topRow: map['topRow']! as int,
    a: _num(map['a'], 1),
    b: _num(map['b'], 0),
    tx: _num(map['tx'], 0),
    c: _num(map['c'], 0),
    d: _num(map['d'], 1),
    ty: _num(map['ty'], 0),
    locations: [
      for (final raw in (map['locations'] as List<Object?>? ?? const []))
        if (raw is Map<Object?, Object?>)
          RobotMapLocation(
            name: (raw['name'] as String?) ?? '',
            x: (raw['x']! as num).toDouble(),
            y: (raw['y']! as num).toDouble(),
          ),
    ],
  );

  static double _num(Object? v, double fallback) =>
      v is num ? v.toDouble() : fallback;

  /// 가공한 지도 PNG.
  final Uint8List png;

  /// 이미지 크기 (픽셀).
  final int width;
  final int height;

  /// 격자 한 칸의 실제 길이 (m).
  final double resolution;

  /// 격자 왼쪽 아래 칸의 실제 좌표 (m).
  final double originX;
  final double originY;

  /// 이미지 왼쪽 끝이 원래 격자의 몇 번째 열인지.
  final int cropLeft;

  /// 이미지 맨 위 행이 원래 격자의 몇 번째 행인지 (격자 첫 행이 맨 아래).
  final int topRow;

  /// 자른 격자 픽셀 (x, y)를 가공한 이미지 픽셀로 옮기는 변환(돌리고 줄임):
  /// x' = [a]·x + [b]·y + [tx], y' = [c]·x + [d]·y + [ty].
  final double a;
  final double b;
  final double tx;
  final double c;
  final double d;
  final double ty;

  /// 지도에 저장된 위치.
  final List<RobotMapLocation> locations;

  /// 실제 좌표 ([x], [y] 미터)를 이미지 위 픽셀 위치로 바꾼다.
  Offset toImage(double x, double y) {
    // 자른 격자 이미지 위 위치 (위쪽이 지도 위쪽).
    final gx = (x - originX) / resolution - cropLeft;
    final gy = topRow - (y - originY) / resolution;
    return Offset(a * gx + b * gy + tx, c * gx + d * gy + ty);
  }

  /// 이름이 [name]과 맞는 저장 위치. 없으면 null.
  ///
  /// 이름이 같거나, 한쪽이 다른 쪽을 포함하면 맞는 것으로 본다 (띄어쓰기·대소문자 무시).
  RobotMapLocation? locationNamed(String name) {
    String squash(String s) => s.replaceAll(RegExp(r'\s'), '').toLowerCase();
    final wanted = squash(name);
    if (wanted.isEmpty) return null;
    for (final l in locations) {
      final n = squash(l.name);
      if (n.isNotEmpty &&
          (n == wanted || n.contains(wanted) || wanted.contains(n))) {
        return l;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [
    png,
    width,
    height,
    resolution,
    originX,
    originY,
    cropLeft,
    topRow,
    a,
    b,
    tx,
    c,
    d,
    ty,
    locations,
  ];
}
