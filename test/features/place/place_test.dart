import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/place/domain/floor.dart';
import 'package:g_mate/features/place/domain/place.dart';

RobotSequence _seq(String name, [List<String> tags = const ['이동', '1층']]) =>
    RobotSequence(id: 'id', name: name, tags: tags);

void main() {
  test('시퀀스 이름에서 태그 단어를 뺀 것이 장소 이름이다', () {
    expect(Place.fromSequence(_seq('1층 교장실 이동')).name, '교장실');
    expect(Place.fromSequence(_seq('1층 모바일로보틱스 동아리실 이동')).name, '모바일로보틱스 동아리실');
  });

  test('이동·층·실내외 태그를 뺀 나머지 태그가 카드 분류다', () {
    final place = Place.fromSequence(
      _seq('1층 교장실 이동', const ['이동', '1층', '실내', '사무실']),
    );

    expect(place.categories, ['사무실']);
    expect(place.meta, '사무실');
    expect(place.floor, '1층');
    expect(place.area, PlaceArea.indoor);
  });

  test('층·실내외 태그가 없으면 어느 쪽에서나 보인다', () {
    final place = Place.fromSequence(_seq('교장실', const ['이동']));

    expect(place.floor, isNull);
    expect(place.area, isNull);
  });

  test('태그와 다른 단어는 그대로 둔다', () {
    expect(Place.fromSequence(_seq('이동식 칠판실 이동')).name, '이동식 칠판실');
  });

  test('이름이 태그뿐이면 시퀀스 이름을 그대로 쓴다', () {
    expect(Place.fromSequence(_seq('이동')).name, '이동');
  });
}
