import 'package:equatable/equatable.dart';

import '../../features/rules/domain/app_rules.dart';

/// 센터 시퀀스 태그: 한 장소로 데려다 주는 시퀀스. 값은 규칙 저장소 tag-rules.yaml(`sequences.kind.place`).
String get placeSequenceTag => AppRules.current.tags.placeKind;

/// 센터 시퀀스 태그: 여러 곳을 돌며 설명하는 투어 시퀀스. 값은 `sequences.kind.tour`.
String get tourSequenceTag => AppRules.current.tags.tourKind;

/// 센터 시퀀스 태그: 투어가 들르는 장소. `장소:방송실`처럼 접두어 뒤에 위치 이름을 쓴다.
/// 값은 `sequences.tourPlace.prefix`. 순서를 고치려면 `장소:1.방송실`처럼 이름 앞에 번호를 붙인다.
String get placeTagPrefix => AppRules.current.tags.tourPlacePrefix;

/// temi 센터에서 만든 시퀀스 한 개. 이동·음성·영상은 시퀀스 안에서 정해지고,
/// 앱은 이 정보로 목록을 보여 주고 id로 재생만 한다.
class RobotSequence extends Equatable {
  const RobotSequence({
    required this.id,
    required this.name,
    this.description = '',
    this.tags = const [],
    this.stepCount = 0,
    this.imageUrl,
  });

  /// 채널로 받은 Map(`id`, `name`, `description`, `tags`, `numberOfSteps`)에서 만든다.
  factory RobotSequence.fromMap(Map<Object?, Object?> map) => RobotSequence(
    id: map['id']! as String,
    name: (map['name'] as String?) ?? '',
    description: (map['description'] as String?) ?? '',
    tags: ((map['tags'] as List<Object?>?) ?? const []).cast<String>(),
    stepCount: (map['numberOfSteps'] as int?) ?? 0,
    imageUrl: _nonEmpty(map['imageUrl'] as String?),
  );

  static String? _nonEmpty(String? s) => (s == null || s.isEmpty) ? null : s;

  final String id;
  final String name;
  final String description;
  final List<String> tags;

  /// 시퀀스 단계 수. 진행 표시의 전체 칸이다.
  final int stepCount;

  /// 센터에서 등록한 대표 이미지 주소(서명된 주소). 없거나 받지 못하면 null.
  final String? imageUrl;

  @override
  List<Object?> get props => [id, name, description, tags, stepCount, imageUrl];
}
