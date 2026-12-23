import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// 센터 지도에 그린 zone 하나. 꼭짓점(`points`)이 이은 다각형 영역이다.
class RobotZone extends Equatable {
  const RobotZone({required this.name, required this.points});

  /// 채널로 받은 Map(`name`, `points`: `[{x, y}, …]`)에서 만든다.
  factory RobotZone.fromMap(Map<Object?, Object?> map) => RobotZone(
    name: ((map['name'] as String?) ?? '').trim(),
    points: [
      for (final p in (map['points'] as List<Object?>? ?? const []))
        if (p is Map)
          math.Point<double>(
            (p['x'] as num).toDouble(),
            (p['y'] as num).toDouble(),
          ),
    ],
  );

  final String name;
  final List<math.Point<double>> points;

  /// [point]가 이 zone 안인지. 꼭짓점이 3개 미만이면 영역이 없어 항상 false.
  bool contains(math.Point<double> point) {
    if (points.length < 3) return false;
    var inside = false;
    for (var i = 0, j = points.length - 1; i < points.length; j = i++) {
      final a = points[i];
      final b = points[j];
      final crosses =
          (a.y > point.y) != (b.y > point.y) &&
          point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x;
      if (crosses) inside = !inside;
    }
    return inside;
  }

  @override
  List<Object?> get props => [name, points];
}

/// 센터 지도에 저장된 위치(이름과 좌표).
class RobotLocation extends Equatable {
  const RobotLocation({required this.name, required this.x, required this.y});

  factory RobotLocation.fromMap(Map<Object?, Object?> map) => RobotLocation(
    name: ((map['name'] as String?) ?? '').trim(),
    x: (map['x'] as num).toDouble(),
    y: (map['y'] as num).toDouble(),
  );

  final String name;
  final double x;
  final double y;

  math.Point<double> get point => math.Point(x, y);

  @override
  List<Object?> get props => [name, x, y];
}

/// 지금 불러온 지도의 zone과 위치. 위치가 어느 zone 안인지 알려 준다.
class RobotZoneMap extends Equatable {
  const RobotZoneMap({
    this.mapName = '',
    this.zones = const [],
    this.locations = const [],
  });

  factory RobotZoneMap.fromMap(Map<Object?, Object?> map) => RobotZoneMap(
    mapName: (map['mapName'] as String?) ?? '',
    zones: [
      for (final z in (map['zones'] as List<Object?>? ?? const []))
        RobotZone.fromMap(z! as Map<Object?, Object?>),
    ],
    locations: [
      for (final l in (map['locations'] as List<Object?>? ?? const []))
        RobotLocation.fromMap(l! as Map<Object?, Object?>),
    ],
  );

  /// zone도 위치도 읽지 못했을 때.
  static const empty = RobotZoneMap();

  /// 지도 이름(층을 알아내는 데 쓴다. 예: "1floor").
  final String mapName;
  final List<RobotZone> zones;
  final List<RobotLocation> locations;

  /// zone이 하나도 없으면 zone으로 지역을 나눌 수 없다.
  bool get hasZones => zones.any((z) => z.name.isNotEmpty);

  /// 이름이 [locationName]인 위치가 들어 있는 zone 이름. 띄어쓰기와 대소문자는 무시한다.
  /// 위치를 못 찾거나 어느 zone에도 안 들어 있으면 null.
  /// zone이 겹치면 지도에 먼저 그려진 것을 쓴다.
  String? zoneOf(String locationName) {
    final key = _normalize(locationName);
    if (key.isEmpty) return null;
    for (final location in locations) {
      if (_normalize(location.name) != key) continue;
      for (final zone in zones) {
        if (zone.name.isNotEmpty && zone.contains(location.point)) {
          return zone.name;
        }
      }
      return null;
    }
    return null;
  }

  /// 확인용 글: 읽은 zone(이름, 꼭짓점 수)과 위치별 소속 zone. 실기에서 zone이 오는지 본다.
  String describe() {
    if (zones.isEmpty) {
      return 'zone 없음 (센터에서 zone을 그렸어도 기기에 내려오지 않으면 비어 있어요)\n'
          '위치 ${locations.length}개';
    }
    final lines = <String>[
      '지도 ${mapName.isEmpty ? '(이름 없음)' : mapName}, 읽은 zone ${zones.length}개, 위치 ${locations.length}개',
      for (final z in zones)
        '- zone ${z.name.isEmpty ? '(이름 없음)' : z.name}: 꼭짓점 ${z.points.length}개',
      if (locations.isEmpty) '위치 좌표를 읽지 못했어요',
      for (final l in locations)
        '· ${l.name} → ${zoneOf(l.name) ?? '어느 zone에도 없음'}',
    ];
    return lines.join('\n');
  }

  static String _normalize(String s) =>
      s.replaceAll(RegExp(r'\s+'), '').toLowerCase();

  @override
  List<Object?> get props => [mapName, zones, locations];
}
