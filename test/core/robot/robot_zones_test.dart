import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_zones.dart';

void main() {
  const square = RobotZone(
    name: '내부',
    points: [Point(0, 0), Point(10, 0), Point(10, 10), Point(0, 10)],
  );
  // 오목한 L자 영역: 오른쪽 위 한 칸(5..10, 5..10)이 비어 있다.
  const lShape = RobotZone(
    name: 'L',
    points: [
      Point(0, 0),
      Point(10, 0),
      Point(10, 5),
      Point(5, 5),
      Point(5, 10),
      Point(0, 10),
    ],
  );

  group('RobotZone.contains', () {
    test('안은 true, 밖은 false', () {
      expect(square.contains(const Point(5, 5)), isTrue);
      expect(square.contains(const Point(11, 5)), isFalse);
      expect(square.contains(const Point(-1, -1)), isFalse);
    });

    test('오목한 다각형의 빈 칸은 밖이다', () {
      expect(lShape.contains(const Point(2, 8)), isTrue);
      expect(lShape.contains(const Point(8, 2)), isTrue);
      expect(lShape.contains(const Point(8, 8)), isFalse);
    });

    test('꼭짓점이 3개 미만이면 영역이 없다', () {
      const line = RobotZone(name: '선', points: [Point(0, 0), Point(5, 5)]);
      expect(line.contains(const Point(1, 1)), isFalse);
    });
  });

  group('RobotZoneMap.zoneOf', () {
    test('위치 이름으로 속한 zone을 찾고 띄어쓰기는 무시한다', () {
      expect(fakeZoneMap.zoneOf('과학실'), '내부');
      expect(fakeZoneMap.zoneOf('운동장'), '외부');
      const map = RobotZoneMap(
        zones: [square],
        locations: [RobotLocation(name: '교무 실', x: 1, y: 1)],
      );
      expect(map.zoneOf('교무실'), '내부');
    });

    test('위치가 없거나 어느 zone에도 안 들어 있으면 null', () {
      expect(fakeZoneMap.zoneOf('없는곳'), isNull);
      expect(fakeZoneMap.zoneOf(''), isNull);
      const map = RobotZoneMap(
        zones: [square],
        locations: [RobotLocation(name: '밖', x: 50, y: 50)],
      );
      expect(map.zoneOf('밖'), isNull);
    });

    test('zone이 하나도 없으면 hasZones가 false', () {
      expect(RobotZoneMap.empty.hasZones, isFalse);
      expect(fakeZoneMap.hasZones, isTrue);
    });
  });

  test('채널 Map에서 만든다', () {
    final map = RobotZoneMap.fromMap({
      'mapName': '1floor',
      'zones': [
        {
          'name': '내부',
          'points': [
            {'x': 0.0, 'y': 0.0},
            {'x': 4, 'y': 0},
            {'x': 4, 'y': 4},
          ],
        },
      ],
      'locations': [
        {'name': '교장실', 'x': 3.0, 'y': 1.0},
      ],
    });
    expect(map.mapName, '1floor');
    expect(map.zones.single.points, hasLength(3));
    expect(map.zoneOf('교장실'), '내부');
  });

  test('describe는 zone이 없다고 알려 준다', () {
    expect(RobotZoneMap.empty.describe(), contains('zone 없음'));
    expect(fakeZoneMap.describe(), contains('과학실 → 내부'));
    expect(fakeZoneMap.describe(), contains('꼭짓점 4개'));
  });
}
