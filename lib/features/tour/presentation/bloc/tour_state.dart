part of 'tour_bloc.dart';

enum TourPhase {
  /// 코스를 불러오는 중.
  loading,

  /// 없는 코스.
  notFound,

  /// 시퀀스를 재생하는 중.
  playing,

  /// temi가 재생 오류를 알림.
  failed,

  /// 끝까지 재생함. 화면은 투어 끝으로 넘어간다.
  finished,

  /// 방문객이 투어를 멈춤. 화면은 홈으로 돌아간다.
  stopped,
}

class TourState extends Equatable {
  const TourState({
    this.phase = TourPhase.loading,
    this.tour,
    this.step = 0,
    this.totalSteps = 0,
    this.progress = 0,
  });

  final TourPhase phase;
  final Tour? tour;

  /// 지금 단계 (1부터, 시작 전은 0).
  final int step;

  /// 전체 단계 수. temi가 알려 주기 전에는 코스의 단계 수다.
  final int totalSteps;

  /// 얼마나 재생했는지 (0~1).
  final double progress;

  TourState copyWith({
    TourPhase? phase,
    Tour? tour,
    int? step,
    int? totalSteps,
    double? progress,
  }) => TourState(
    phase: phase ?? this.phase,
    tour: tour ?? this.tour,
    step: step ?? this.step,
    totalSteps: totalSteps ?? this.totalSteps,
    progress: progress ?? this.progress,
  );

  @override
  List<Object?> get props => [phase, tour, step, totalSteps, progress];
}
