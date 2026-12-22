import 'package:equatable/equatable.dart';

/// temi 센터에 등록된 지도 한 장. 층마다 지도 하나를 쓴다.
class RobotMap extends Equatable {
  const RobotMap({required this.id, required this.name});

  /// 채널로 받은 Map(`id`, `name`)에서 만든다.
  factory RobotMap.fromMap(Map<Object?, Object?> map) =>
      RobotMap(id: map['id']! as String, name: (map['name'] as String?) ?? '');

  /// `loadMap`에 넘기는 지도 id.
  final String id;

  /// 센터에서 정한 지도 이름(예: "1floor", "1층").
  final String name;

  @override
  List<Object?> get props => [id, name];
}
