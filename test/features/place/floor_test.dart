import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/features/place/domain/floor.dart';

void main() {
  test('층 표기를 "N층"으로 통일한다', () {
    expect(Floor.labelOf('1floor'), '1층');
    expect(Floor.labelOf('2F'), '2층');
    expect(Floor.labelOf('3 층'), '3층');
    expect(Floor.labelOf('B1'), '지하1층');
    expect(Floor.labelOf('지하 2층'), '지하2층');
    expect(Floor.labelOf('본관'), isNull);
    expect(Floor.labelOf('이동'), isNull);
  });

  test('층 순서는 지하, 1층, 2층 순이고 층이 아닌 것은 뒤다', () {
    final labels = ['3층', '지하1층', '기타', '1층']..sort(Floor.compareLabels);
    expect(labels, ['지하1층', '1층', '3층', '기타']);
  });

  test('시퀀스 태그에서 층과 실내·실외를 읽는다', () {
    expect(Floor.fromTags(['이동', '1층', '실외']), '1층');
    expect(PlaceArea.fromTags(['이동', '1층', '실외']), PlaceArea.outdoor);
    expect(PlaceArea.fromTags(['이동']), isNull);
  });
}
