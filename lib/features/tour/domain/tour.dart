import 'package:equatable/equatable.dart';

import '../../../core/robot/robot_sequence.dart';

/// 여러 곳을 돌며 설명하는 학교 투어. 센터에서 만든 "투어" 시퀀스 하나다.
///
/// 들르는 곳과 순서, 설명은 시퀀스가 정하므로 앱은 이름·설명·단계 수만 안다.
class Tour extends Equatable {
  const Tour({
    required this.key,
    required this.name,
    this.description = '',
    this.stepCount = 0,
  });

  factory Tour.fromSequence(RobotSequence sequence) => Tour(
    key: sequence.id,
    name: sequence.name,
    description: sequence.description,
    stepCount: sequence.stepCount,
  );

  /// 시퀀스 id. 경로와 재생에 쓴다.
  final String key;

  /// 화면에 보이는 코스 이름 (예: '첫 방문 코스').
  final String name;

  /// 코스를 소개하는 글.
  final String description;

  /// 시퀀스 단계 수. 진행 표시의 전체 칸이다.
  final int stepCount;

  @override
  List<Object?> get props => [key, name, description, stepCount];
}
