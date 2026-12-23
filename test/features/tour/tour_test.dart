import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/tour/domain/tour.dart';

void main() {
  test('장소 태그에서 장소 목록을 읽고 설명은 그대로 둔다', () {
    final tour = Tour.fromSequence(
      const RobotSequence(
        id: 't',
        name: '첫 방문 코스',
        description: '처음 오신 분을 위한 코스예요.\n장소: 아무 글이나 쓸 수 있어요',
        tags: [tourSequenceTag, '1층', '실내', '장소:방송실', '장소:커뮤니티존', '장소:인쇄실'],
        stepCount: 4,
      ),
    );

    expect(tour.description, '처음 오신 분을 위한 코스예요.\n장소: 아무 글이나 쓸 수 있어요');
    expect(tour.placeNames, ['방송실', '커뮤니티존', '인쇄실']);
    expect(tour.placeCountLabel, '장소 3곳');
    // 장소 태그는 지역이 아니다.
    expect(tour.regions, ['1층 내부']);
  });

  test('번호가 붙은 장소 태그는 번호 순서가 먼저이고 번호 없는 태그는 뒤에 태그 순서로', () {
    expect(
      Tour.placeNamesFromTags([
        '장소:인쇄실',
        '장소:2.도서관',
        '장소:1. 방송실',
        '투어',
        '장소:2.과학실',
      ]),
      ['방송실', '도서관', '과학실', '인쇄실'],
    );
  });

  test('장소 태그가 없으면 장소 수는 보이지 않는다', () {
    final tour = Tour.fromSequence(
      const RobotSequence(
        id: 't',
        name: '코스',
        description: '한 바퀴 도는 코스예요.',
        tags: [tourSequenceTag],
      ),
    );

    expect(tour.placeNames, isEmpty);
    expect(tour.placeCountLabel, isNull);
    expect(Tour.placeNamesFromTags(['장소:', '장소: ']), isEmpty);
  });

  group('zone으로 지역 정하기', () {
    RobotSequence tour(
      String places, [
      List<String> tags = const [tourSequenceTag],
    ]) => RobotSequence(
      id: 't',
      name: '코스',
      description: '소개',
      tags: [...tags, for (final n in places.split(', ')) '$placeTagPrefix$n'],
    );

    test('지역 태그가 있으면 zone이 달라도 태그가 먼저다', () {
      // 장소는 모두 내부 zone이지만 태그는 1층 외부.
      expect(
        Tour.fromSequence(
          tour('과학실, 도서관', const [tourSequenceTag, '1층', '실외']),
          zones: fakeZoneMap,
        ).regions,
        ['1층 외부'],
      );
    });

    test('지역 태그가 없으면 장소가 모두 같은 zone일 때 그 zone이 지역이다', () {
      expect(Tour.fromSequence(tour('과학실, 도서관'), zones: fakeZoneMap).regions, [
        '1층 내부',
      ]);
    });

    test('지역 태그도 없고 zone이 갈리면 지역 없음(모든 지역에서 보임)', () {
      expect(
        Tour.fromSequence(tour('과학실, 운동장'), zones: fakeZoneMap).regions,
        isEmpty,
      );
    });

    test('장소 태그가 없으면 지역 태그로 대신한다', () {
      final t = Tour.fromSequence(
        const RobotSequence(
          id: 't',
          name: '코스',
          tags: [tourSequenceTag, '1층', '실외'],
        ),
        zones: fakeZoneMap,
      );
      expect(t.regions, ['1층 외부']);
    });
  });
}
