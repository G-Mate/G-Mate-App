part of 'guide_bloc.dart';

enum GuidePhase {
  /// 장소를 불러오는 중.
  loading,

  /// 없는 장소.
  notFound,

  /// 목적지로 가는 중.
  moving,

  /// 도착. 화면은 도착·설명으로 넘어간다.
  arrived,

  /// 로봇이 이동을 포기함 (temi ABORT).
  failed,

  /// 방문객이 안내를 멈춤. 화면은 홈으로 돌아간다.
  stopped,
}

class GuideState extends Equatable {
  const GuideState({this.phase = GuidePhase.loading, this.place});

  final GuidePhase phase;
  final Place? place;

  GuideState copyWith({GuidePhase? phase, Place? place}) =>
      GuideState(phase: phase ?? this.phase, place: place ?? this.place);

  @override
  List<Object?> get props => [phase, place];
}
