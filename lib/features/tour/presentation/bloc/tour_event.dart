part of 'tour_bloc.dart';

sealed class TourEvent extends Equatable {
  const TourEvent();

  @override
  List<Object?> get props => [];
}

/// 화면에 들어오면 코스를 불러오고 시퀀스 재생을 시작한다.
final class TourStarted extends TourEvent {
  const TourStarted();
}

/// [투어 마치기]: temi가 끝을 알리지 못했을 때 방문객이 직접 투어를 마친다.
final class TourFinishRequested extends TourEvent {
  const TourFinishRequested();
}

/// 재생하지 못했을 때 [다시 시도].
final class TourRetryRequested extends TourEvent {
  const TourRetryRequested();
}

/// [투어 중지].
final class TourStopRequested extends TourEvent {
  const TourStopRequested();
}

final class _TourRobotEventReceived extends TourEvent {
  const _TourRobotEventReceived(this.event);

  final RobotEvent event;

  @override
  List<Object?> get props => [event];
}
