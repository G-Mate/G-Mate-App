import 'package:equatable/equatable.dart';

import '../../../core/robot/robot_sequence.dart';
import '../../../core/robot/robot_zones.dart';
import '../../place/domain/region.dart';

/// 여러 곳을 돌며 설명하는 학교 투어. 센터에서 만든 "투어" 시퀀스 하나다.
///
/// 들르는 곳과 순서, 설명은 시퀀스가 정하므로 앱은 이름·설명·단계 수만 안다.
/// (장소 목록은 설명 마지막 줄에 적힌 것을 읽는다.)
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

  /// 설명의 `장소:` 줄 이름들이 모두 같은 [zones]의 zone 안이면 그 zone을 지역으로 쓰고,
  /// 아니면 시퀀스 태그로 대신한다.
  factory Tour.fromSequence(
    RobotSequence sequence, {
    RobotZoneMap zones = RobotZoneMap.empty,
  }) {
    final (description, placeNames) = parseDescription(sequence.description);
    return Tour(
      key: sequence.id,
      name: sequence.name,
      description: description,
      stepCount: sequence.stepCount,
      imageUrl: sequence.imageUrl,
      regions:
          Regions.fromZones(zones, placeNames, tags: sequence.tags) ??
          Regions.fromTags(sequence.tags),
      placeNames: placeNames,
    );
  }

  static final _placesLine = RegExp(r'^장소\s*[:：]\s*(.+)$');

  /// 시퀀스 설명을 소개 글과 들르는 장소 목록으로 나눈다.
  ///
  /// SDK는 시퀀스 단계별 장소를 주지 않아서, 센터에서 설명의 마지막 줄에
  /// `장소: 방송실, 커뮤니티존, 인쇄실`처럼 적은 것을 읽는다. 그 줄은 소개 글에서 뺀다.
  /// 그런 줄이 없으면 소개 글은 그대로이고 장소 목록은 비어 있다.
  static (String, List<String>) parseDescription(String description) {
    final lines = description.trimRight().split('\n');
    final match = _placesLine.firstMatch(lines.last.trim());
    if (match == null) return (description, const []);
    final names = [
      for (final n in match.group(1)!.split(RegExp(r'[,，、]')))
        if (n.trim().isNotEmpty) n.trim(),
    ];
    if (names.isEmpty) return (description, const []);
    return (lines.take(lines.length - 1).join('\n').trim(), names);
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

  /// 들르는 장소 이름(순서대로). 센터 설명의 `장소: 방송실, 커뮤니티존` 줄에서 읽는다.
  /// 그 줄이 없으면 비어 있고 화면은 장소 버튼과 개수를 숨긴다.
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
