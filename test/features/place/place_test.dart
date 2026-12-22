import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/place/domain/place.dart';
import 'package:g_mate/features/place/domain/region.dart';

RobotSequence _seq(String name, [List<String> tags = const ['이동', '1층']]) =>
    RobotSequence(id: 'id', name: name, tags: tags);

void main() {
  test('시퀀스 이름에서 태그 단어를 뺀 것이 장소 이름이다', () {
    expect(Place.fromSequence(_seq('1층 교장실 이동')).name, '교장실');
    expect(Place.fromSequence(_seq('1층 모바일로보틱스 동아리실 이동')).name, '모바일로보틱스 동아리실');
  });

  test('이동 태그를 뺀 층·실내외 태그가 지역이 된다', () {
    final place = Place.fromSequence(
      _seq('1층 교장실 이동', const ['이동', '1층', '실내']),
    );

    expect(place.regions, ['1층 내부']);
    expect(place.regionLabel, '1층 내부');
  });

  test('지역 태그가 없으면 지역도 비어 어느 지역에서나 보인다', () {
    final place = Place.fromSequence(_seq('교장실', const ['이동']));

    expect(place.regions, isEmpty);
    expect(Regions.isVisible(place.regions, '2층'), isTrue);
  });

  test('태그와 다른 단어는 그대로 둔다', () {
    expect(Place.fromSequence(_seq('이동식 칠판실 이동')).name, '이동식 칠판실');
  });

  test('이름이 태그뿐이면 시퀀스 이름을 그대로 쓴다', () {
    expect(Place.fromSequence(_seq('이동')).name, '이동');
  });

  group('zone으로 지역 정하기', () {
    test('이름이 같은 위치가 든 zone이 지역이 되고 태그보다 먼저다', () {
      // 태그는 1층 외부지만 위치는 내부 zone 안에 있다.
      final place = Place.fromSequence(
        _seq('과학실', const ['이동', '1층', '실외']),
        zones: fakeZoneMap,
      );
      expect(place.regions, ['1층 내부']);
    });

    test('맞는 위치가 없으면 태그로 대신한다', () {
      final place = Place.fromSequence(
        _seq('없는곳', const ['이동', '1층', '실외']),
        zones: fakeZoneMap,
      );
      expect(place.regions, ['1층 외부']);
    });

    test('zone이 없으면 태그로 대신한다', () {
      final place = Place.fromSequence(_seq('과학실', const ['이동', '1층', '실외']));
      expect(place.regions, ['1층 외부']);
    });
  });
}
