import 'package:equatable/equatable.dart';

import '../../../core/robot/robot_sequence.dart';

/// 안내할 수 있는 학교 안 장소. 센터에서 만든 "이동" 시퀀스 하나다.
///
/// 이동과 안내 멘트는 시퀀스가 하므로 앱은 이름과 설명만 보여 준다.
class Place extends Equatable {
  const Place({
    required this.key,
    required this.name,
    this.description = '',
    this.stepCount = 0,
    this.mapKey,
    this.imageUrl,
  });

  factory Place.fromSequence(RobotSequence sequence, {String? mapKey}) => Place(
    key: sequence.id,
    name: locationName(sequence),
    description: sequence.description,
    stepCount: sequence.stepCount,
    mapKey: mapKey,
    imageUrl: sequence.imageUrl,
  );

  /// 시퀀스 이름에서 이동 태그([placeSequenceTag])와 같은 단어를 뺀 장소 이름.
  /// 예: "1층 교장실 이동" → "1층 교장실". 다 빠지면 시퀀스 이름 그대로 쓴다.
  static String locationName(RobotSequence sequence) {
    final words = sequence.name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && w != placeSequenceTag);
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

  /// 1층 평면도 방 키. 이름이 평면도의 방과 맞을 때만 있고, 없으면 지도는 전체를 보여 준다.
  final String? mapKey;

  /// 센터에서 등록한 대표 이미지 주소. 없으면 화면은 아이콘 그림을 쓴다.
  final String? imageUrl;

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
    mapKey,
    imageUrl,
  ];
}
