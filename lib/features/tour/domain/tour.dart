import 'package:equatable/equatable.dart';

import '../../../core/robot/robot_sequence.dart';
import '../../../core/robot/robot_zones.dart';
import '../../place/domain/region.dart';
import '../../rules/domain/app_rules.dart';

/// 여러 곳을 돌며 설명하는 학교 투어. 센터에서 만든 "투어" 시퀀스 하나다.
///
/// 들르는 곳과 순서, 설명은 시퀀스가 정하므로 앱은 이름·설명·단계 수만 안다.
/// (들르는 장소 목록은 `장소:이름` 태그에서 읽고, 설명은 읽거나 떼지 않는다.)
class Tour extends Equatable {
  const Tour({
    required this.key,
    required this.name,
    this.description = '',
    this.stepCount = 0,
    this.imageUrl,
    this.regions = const [],
    this.placeNames = const [],
  });

  /// 지역은 시퀀스의 지역 태그(`1층`+`실내` 등)가 먼저다. 투어는 내부와 외부를 함께 도는
  /// 경로일 수 있어서 사람이 단 태그를 믿는다. 지역 태그가 하나도 없을 때만, `장소:이름`
  /// 태그가 가리키는 위치가 모두 같은 [zones]의 zone 안이면 그 zone을 지역으로 쓴다.
  /// 설명은 그대로 둔다.
  factory Tour.fromSequence(
    RobotSequence sequence, {
    RobotZoneMap zones = RobotZoneMap.empty,
  }) {
    final placeNames = placeNamesFromTags(sequence.tags);
    final tagRegions = Regions.fromTags(sequence.tags);
    return Tour(
      key: sequence.id,
      name: sequence.name,
      description: sequence.description,
      stepCount: sequence.stepCount,
      imageUrl: sequence.imageUrl,
      regions: tagRegions.isNotEmpty
          ? tagRegions
          : Regions.fromZones(zones, placeNames, tags: sequence.tags) ??
                const [],
      placeNames: placeNames,
    );
  }

  /// 태그 `장소:이름`에서 들르는 장소 이름을 순서대로 읽는다.
  ///
  /// 순서는 태그 순서다. `장소:1.방송실`처럼 번호가 붙은 태그가 있으면 번호 순서가 먼저이고
  /// (같은 번호는 태그 순서), 번호 없는 태그는 그 뒤에 태그 순서로 놓는다.
  static List<String> placeNamesFromTags(Iterable<String> tags) {
    final rules = AppRules.current.tags;
    final numbered = <(int, String)>[];
    final plain = <String>[];
    for (final tag in tags) {
      final t = tag.trim();
      if (!t.startsWith(rules.tourPlacePrefix)) continue;
      final body = t.substring(rules.tourPlacePrefix.length).trim();
      if (body.isEmpty) continue;
      final match = rules.tourPlaceNumber.firstMatch(body);
      if (match != null) {
        numbered.add((int.parse(match.group(1)!), match.group(2)!.trim()));
      } else {
        plain.add(body);
      }
    }
    // List.sort는 안정적이지 않아 번호가 같을 때 태그 순서를 지키려고 위치를 함께 쓴다.
    final indexed = [for (var i = 0; i < numbered.length; i++) (i, numbered[i])]
      ..sort((a, b) {
        final byNumber = a.$2.$1.compareTo(b.$2.$1);
        return byNumber != 0 ? byNumber : a.$1.compareTo(b.$1);
      });
    return [for (final e in indexed) e.$2.$2, ...plain];
  }

  /// 시퀀스 id. 경로와 재생에 쓴다.
  final String key;

  /// 화면에 보이는 코스 이름 (예: '첫 방문 코스').
  final String name;

  /// 코스를 소개하는 글.
  final String description;

  /// 시퀀스 단계 수. 진행 표시의 전체 칸이다.
  final int stepCount;

  /// 센터에서 등록한 대표 이미지 주소. 없으면 화면은 아이콘 그림을 쓴다.
  final String? imageUrl;

  /// 이 투어가 도는 지역(예: `1층 내부`). 센터 zone(우선) 또는 시퀀스 태그에서 정한다.
  /// 비어 있으면 어느 지역을 골라도 보인다.
  final List<String> regions;

  /// 들르는 장소 이름(순서대로). 센터 태그 `장소:방송실`에서 읽는다.
  /// 그 태그가 없으면 비어 있고 화면은 장소 버튼과 개수를 숨긴다.
  final List<String> placeNames;

  /// 확인 화면 버튼에 보이는 장소 수 글(예: `장소 5곳`). 장소 목록이 없으면 null.
  String? get placeCountLabel =>
      placeNames.isEmpty ? null : '장소 ${placeNames.length}곳';

  @override
  List<Object?> get props => [
    key,
    name,
    description,
    stepCount,
    imageUrl,
    regions,
    placeNames,
  ];
}
