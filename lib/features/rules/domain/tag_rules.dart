import 'package:equatable/equatable.dart';

/// 층 태그 한 가지 모양. [regex]에 맞으면 [label]의 `{1}`을 첫 번째 괄호 값으로 바꾼 이름이 층이다.
class FloorPattern extends Equatable {
  FloorPattern({
    required String pattern,
    required this.label,
    this.ignoreCase = false,
  }) : source = pattern,
       regex = RegExp(pattern, caseSensitive: !ignoreCase);

  final String source;
  final bool ignoreCase;
  final RegExp regex;
  final String label;

  /// [text]가 이 모양이면 층 이름(예: `1층`), 아니면 null.
  String? labelOf(String text) {
    final match = regex.firstMatch(text.trim());
    if (match == null) return null;
    return label.replaceAllMapped(RegExp(r'\{(\d+)\}'), (m) {
      final index = int.parse(m.group(1)!);
      return index <= match.groupCount ? (match.group(index) ?? '') : '';
    });
  }

  @override
  List<Object?> get props => [source, ignoreCase, label];
}

/// 내부·외부 한 가지. 태그 [tag]가 붙거나 센터 zone 이름이 [zoneName]이면 이 구분이다.
class AreaRule extends Equatable {
  const AreaRule({
    required this.tag,
    required this.zoneName,
    required this.regionSuffix,
  });

  /// 시퀀스 태그(예: `실내`).
  final String tag;

  /// 센터 지도 zone 이름(예: `내부`).
  final String zoneName;

  /// 지역 이름 뒤에 붙는 말(예: `내부` → `1층 내부`).
  final String regionSuffix;

  @override
  List<Object?> get props => [tag, zoneName, regionSuffix];
}

/// 센터 시퀀스 태그를 읽는 규칙(tag-rules.yaml).
class TagRules extends Equatable {
  TagRules({
    required this.placeKind,
    required this.tourKind,
    required this.floorPatterns,
    required this.indoor,
    required this.outdoor,
    required this.tourPlacePrefix,
    required this.tourPlaceNumberPattern,
    required this.regionAll,
  }) : tourPlaceNumber = RegExp(tourPlaceNumberPattern);

  /// 장소 이동 시퀀스 태그(`이동`).
  final String placeKind;

  /// 투어 시퀀스 태그(`투어`).
  final String tourKind;
  final List<FloorPattern> floorPatterns;
  final AreaRule indoor;
  final AreaRule outdoor;

  /// 투어 장소 태그 접두어(`장소:`).
  final String tourPlacePrefix;
  final String tourPlaceNumberPattern;
  final RegExp tourPlaceNumber;

  /// 모든 지역을 뜻하는 이름(`전체`).
  final String regionAll;

  /// [text]가 층 표기이면 층 이름(`1층`, `지하1층`), 아니면 null.
  String? floorLabelOf(String text) {
    for (final pattern in floorPatterns) {
      final label = pattern.labelOf(text);
      if (label != null) return label;
    }
    return null;
  }

  /// [tags] 중 첫 층 태그의 층 이름. 없으면 null.
  String? floorFromTags(Iterable<String> tags) {
    for (final tag in tags) {
      final label = floorLabelOf(tag);
      if (label != null) return label;
    }
    return null;
  }

  /// [tags] 중 실내·실외 태그. 없으면 null. 둘 다 있으면 먼저 나온 것.
  AreaRule? areaFromTags(Iterable<String> tags) {
    for (final tag in tags) {
      final t = tag.trim();
      if (t == indoor.tag) return indoor;
      if (t == outdoor.tag) return outdoor;
    }
    return null;
  }

  /// 센터 zone 이름이 내부·외부 중 하나이면 그 구분. 아니면 null.
  AreaRule? areaFromZone(String zoneName) {
    final z = zoneName.trim();
    if (z == indoor.zoneName) return indoor;
    if (z == outdoor.zoneName) return outdoor;
    return null;
  }

  @override
  List<Object?> get props => [
    placeKind,
    tourKind,
    floorPatterns,
    indoor,
    outdoor,
    tourPlacePrefix,
    tourPlaceNumberPattern,
    regionAll,
  ];
}
