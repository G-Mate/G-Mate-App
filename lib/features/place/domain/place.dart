import 'package:equatable/equatable.dart';

import '../../../core/robot/robot_sequence.dart';
import '../../../core/robot/robot_zones.dart';
import 'region.dart';

/// 안내할 수 있는 학교 안 장소. 센터에서 만든 "이동" 시퀀스 하나다.
///
/// 이동과 안내 멘트는 시퀀스가 하므로 앱은 이름과 설명만 보여 준다.
class Place extends Equatable {
  const Place({
    required this.key,
    required this.name,
    this.description = '',
    this.stepCount = 0,
    this.imageUrl,
    this.regions = const [],
  });

  /// [zones]에서 이 장소와 이름이 같은 위치가 어느 zone 안인지 찾아 지역으로 쓴다.
  /// 못 찾으면 시퀀스 태그로 대신한다.
  factory Place.fromSequence(
    RobotSequence sequence, {
    RobotZoneMap zones = RobotZoneMap.empty,
  }) {
    final name = locationName(sequence);
    return Place(
      key: sequence.id,
      name: name,
      description: sequence.description,
      stepCount: sequence.stepCount,
      imageUrl: sequence.imageUrl,
      regions:
          Regions.fromZones(zones, [name], tags: sequence.tags) ??
          Regions.fromTags(sequence.tags),
    );
  }

  /// 시퀀스 이름에서 태그와 같은 단어("1층", "이동")를 뺀 장소 이름.
  /// 예: "1층 교장실 이동" → "교장실". 다 빠지면 시퀀스 이름 그대로 쓴다.
  static String locationName(RobotSequence sequence) {
    final words = sequence.name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !sequence.tags.contains(w));
    final name = words.join(' ');
    return name.isEmpty ? sequence.name : name;
  }

  /// 시퀀스 id. 경로와 재생에 쓴다.
  final String key;

  /// 화면에 보이는 이름.
  final String name;

  /// 장소 확인 화면에 보여 주는 설명.
  final String description;

  /// 시퀀스 단계 수.
  final int stepCount;

  /// 센터에서 등록한 대표 이미지 주소. 없으면 화면은 아이콘 그림을 쓴다.
  final String? imageUrl;

  /// 이 장소가 있는 지역(예: `1층 내부`). 센터 zone(우선) 또는 시퀀스 태그에서 정한다.
  /// 비어 있으면 어느 지역을 골라도 보인다.
  final List<String> regions;

  /// 카드 이름 옆에 보여 주는 지역 글. 지역이 없으면 빈 글.
  String get regionLabel => regions.join(' · ');

  /// [query]가 이름이나 설명에 들어 있는지. 띄어쓰기는 무시한다.
  bool matches(String query) {
    final q = _normalize(query);
    if (q.isEmpty) return true;
    return _normalize(name).contains(q) || _normalize(description).contains(q);
  }

  static String _normalize(String s) => s.replaceAll(' ', '').toLowerCase();

  @override
  List<Object?> get props => [
    key,
    name,
    description,
    stepCount,
    imageUrl,
    regions,
  ];
}
