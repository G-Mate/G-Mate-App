import 'package:equatable/equatable.dart';

import '../../rules/domain/app_rules.dart';
import '../../rules/domain/tag_rules.dart';

/// 장소가 있는 곳의 구분: 건물 안(실내)인지 바깥(실외)인지.
///
/// 시퀀스 태그의 "실내", "실외"로 구분한다. 태그 이름과 지역 이름 뒤에 붙는 말은
/// 규칙 저장소 tag-rules.yaml에서 읽는다.
enum PlaceArea {
  indoor,
  outdoor;

  AreaRule get _rule {
    final tags = AppRules.current.tags;
    return this == indoor ? tags.indoor : tags.outdoor;
  }

  /// 화면 글자이자 센터 시퀀스 태그(예: `실내`).
  String get label => _rule.tag;

  /// 지역 이름 뒤에 붙는 말(예: `1층` + `내부` → `1층 내부`).
  String get regionSuffix => _rule.regionSuffix;

  /// 센터 zone 이름(예: `내부`).
  String get zoneName => _rule.zoneName;

  /// 시퀀스 태그 중 실내·실외 태그. 없으면 null.
  static PlaceArea? fromTags(Iterable<String> tags) {
    final rules = AppRules.current.tags;
    final rule = rules.areaFromTags(tags);
    if (rule == null) return null;
    return identical(rule, rules.indoor) ? indoor : outdoor;
  }

  /// 센터 zone 이름이 내부·외부 중 하나이면 그 구분. 아니면 null.
  static PlaceArea? fromZoneName(String zoneName) {
    final rules = AppRules.current.tags;
    final rule = rules.areaFromZone(zoneName);
    if (rule == null) return null;
    return identical(rule, rules.indoor) ? indoor : outdoor;
  }
}

/// 층 하나. 센터에서 층마다 지도 하나를 등록한다.
class Floor extends Equatable {
  const Floor({required this.label, this.mapId});

  /// 화면 글자(예: "1층", "지하1층").
  final String label;

  /// 이 층의 temi 지도 id. 지도가 없으면(장소 태그로만 알게 된 층) null.
  final String? mapId;

  /// 이름이 "1층", "1floor", "1F", "B1" 같은 층 표기이면 층 라벨("1층", "지하1층")로 바꾼다.
  /// 층 표기가 아니면 null. 층 표기 모양은 tag-rules.yaml(`sequences.floor`)에서 읽는다.
  static String? labelOf(String text) =>
      AppRules.current.tags.floorLabelOf(text);

  /// 시퀀스 태그 중 층 표기. 없으면 null.
  static String? fromTags(Iterable<String> tags) =>
      AppRules.current.tags.floorFromTags(tags);

  /// 층 순서: 지하, 1층, 2층… 순. 층 표기가 아닌 라벨은 뒤로.
  static int compareLabels(String a, String b) =>
      _order(a).compareTo(_order(b));

  static int _order(String label) {
    final basement = RegExp(r'^지하(\d+)층$').firstMatch(label);
    if (basement != null) return -int.parse(basement.group(1)!);
    final normal = RegExp(r'^(\d+)층$').firstMatch(label);
    if (normal != null) return int.parse(normal.group(1)!);
    return 1 << 30;
  }

  @override
  List<Object?> get props => [label, mapId];
}
