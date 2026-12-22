import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/robot_zones.dart';
import 'package:g_mate/features/place/domain/region.dart';

void main() {
  test('층과 실내·실외 태그는 하나의 지역으로 합친다', () {
    expect(Regions.fromTags(['이동', '1층', '실내']), ['1층 내부']);
    expect(Regions.fromTags(['이동', '1층', '실외']), ['1층 외부']);
  });

  test('층만 있으면 층이 지역이고, 이동·투어 태그는 뺀다', () {
    expect(Regions.fromTags(['투어', '2층']), ['2층']);
    expect(Regions.fromTags(['이동']), isEmpty);
  });

  test('지역 태그가 없는 것은 어느 지역에서나 보이고, 전체(null)는 모두 보인다', () {
    expect(Regions.isVisible(const [], '1층 내부'), isTrue);
    expect(Regions.isVisible(const ['2층'], null), isTrue);
    expect(Regions.isVisible(const ['2층'], '1층 내부'), isFalse);
    expect(Regions.isVisible(const ['1층 내부'], '1층 내부'), isTrue);
    // 층 태그만 있으면 그 층의 내부·외부에서 모두 보인다.
    expect(Regions.isVisible(const ['1층'], '1층 외부'), isTrue);
  });

  test('지역은 층 순서로 정렬하고 층 표기를 뽑는다', () {
    final regions = ['2층', '1층 외부', '1층 내부']..sort(Regions.compare);
    expect(regions, ['1층 내부', '1층 외부', '2층']);
    expect(Regions.floorOf('1층 내부'), '1층');
    expect(Regions.floorOf('본관'), isNull);
  });

  group('fromZones', () {
    const zones = RobotZoneMap(
      mapName: '1floor',
      zones: [
        RobotZone(
          name: '내부',
          points: [Point(0, 0), Point(10, 0), Point(10, 10), Point(0, 10)],
        ),
        RobotZone(
          name: '외부',
          points: [Point(10, 0), Point(20, 0), Point(20, 10), Point(10, 10)],
        ),
      ],
      locations: [
        RobotLocation(name: '교장실', x: 2, y: 2),
        RobotLocation(name: '도서관', x: 5, y: 5),
        RobotLocation(name: '운동장', x: 15, y: 5),
      ],
    );

    test('층(지도 이름) + zone 이름', () {
      expect(Regions.fromZones(zones, ['교장실']), ['1층 내부']);
      expect(Regions.fromZones(zones, ['운동장']), ['1층 외부']);
    });

    test('층을 모르면 zone 이름만, 태그에 층이 있으면 그 층', () {
      const noName = RobotZoneMap(
        zones: [
          RobotZone(
            name: '내부',
            points: [Point(0, 0), Point(9, 0), Point(9, 9)],
          ),
        ],
        locations: [RobotLocation(name: 'A', x: 6, y: 2)],
      );
      expect(Regions.fromZones(noName, ['A']), ['내부']);
      expect(Regions.fromZones(noName, ['A'], tags: ['2층']), ['2층 내부']);
    });

    test('zone 이름에 층이 있으면 그대로 쓴다', () {
      const named = RobotZoneMap(
        mapName: '1floor',
        zones: [
          RobotZone(
            name: '1층 내부',
            points: [Point(0, 0), Point(9, 0), Point(9, 9)],
          ),
        ],
        locations: [RobotLocation(name: 'A', x: 6, y: 2)],
      );
      expect(Regions.fromZones(named, ['A']), ['1층 내부']);
    });

    test('여러 위치가 모두 같은 zone일 때만 정한다', () {
      expect(Regions.fromZones(zones, ['교장실', '도서관']), ['1층 내부']);
      expect(Regions.fromZones(zones, ['교장실', '운동장']), isNull);
      expect(Regions.fromZones(zones, ['교장실', '없는곳']), isNull);
      expect(Regions.fromZones(zones, const []), isNull);
    });

    test('zone이 없으면 null', () {
      expect(Regions.fromZones(RobotZoneMap.empty, ['교장실']), isNull);
    });
  });
}
