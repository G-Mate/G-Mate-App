import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/tour/domain/tour.dart';

void main() {
  test('설명 마지막 줄의 장소 목록을 읽고 설명에서는 뺀다', () {
    final tour = Tour.fromSequence(
      const RobotSequence(
        id: 't',
        name: '첫 방문 코스',
        description: '처음 오신 분을 위한 코스예요.\n장소: 방송실, 커뮤니티존, 인쇄실',
        tags: [tourSequenceTag, '1층', '실내'],
        stepCount: 4,
      ),
    );

    expect(tour.description, '처음 오신 분을 위한 코스예요.');
    expect(tour.placeNames, ['방송실', '커뮤니티존', '인쇄실']);
    expect(tour.placeCountLabel, '장소 3곳');
    expect(tour.regions, ['1층 내부']);
  });

  test('장소 줄이 없으면 설명은 그대로이고 장소 수는 보이지 않는다', () {
    final (description, names) = Tour.parseDescription('한 바퀴 도는 코스예요.');

    expect(description, '한 바퀴 도는 코스예요.');
    expect(names, isEmpty);
    expect(const Tour(key: 'k', name: '코스').placeCountLabel, isNull);
  });

  group('zone으로 지역 정하기', () {
    RobotSequence tour(
      String places, [
      List<String> tags = const [tourSequenceTag],
    ]) => RobotSequence(
      id: 't',
      name: '코스',
      description: '소개\n장소: $places',
      tags: tags,
    );

    test('장소가 모두 같은 zone이면 그 zone이 지역이다', () {
      expect(Tour.fromSequence(tour('과학실, 도서관'), zones: fakeZoneMap).regions, [
        '1층 내부',
      ]);
    });

    test('zone이 갈리면 태그로 대신한다(태그도 없으면 모든 지역에서 보임)', () {
      expect(
        Tour.fromSequence(tour('과학실, 운동장'), zones: fakeZoneMap).regions,
        isEmpty,
      );
      expect(
        Tour.fromSequence(
          tour('과학실, 운동장', const [tourSequenceTag, '1층']),
          zones: fakeZoneMap,
        ).regions,
        ['1층'],
      );
    });

    test('장소 줄이 없으면 태그로 대신한다', () {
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
