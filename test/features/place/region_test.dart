import 'package:flutter_test/flutter_test.dart';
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
}
