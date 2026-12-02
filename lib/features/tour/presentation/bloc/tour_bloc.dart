import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/robot/robot_controller.dart';
import '../../../../core/robot/robot_event.dart';
import '../../../../core/robot/sequence_tracker.dart';
import '../../domain/tour.dart';
import '../../domain/tour_repository.dart';

part 'tour_event.dart';
part 'tour_state.dart';

/// 투어 한 번: 코스의 "투어" 시퀀스를 재생하고 끝나면 투어 끝으로 넘어간다.
///
/// 들르는 곳, 이동, 설명은 모두 시퀀스가 한다. 이 Bloc은 재생을 시작·멈추고
/// temi가 알려 주는 단계로 진행 정도를 보여 주기만 한다.
class TourBloc extends Bloc<TourEvent, TourState> {
  TourBloc({
    required RobotController robot,
    required TourRepository tours,
    required this.tourKey,
  }) : _robot = robot,
       _tours = tours,
       super(const TourState()) {
    on<TourStarted>(_onStarted);
    on<TourFinishRequested>(_onFinishRequested);
    on<TourRetryRequested>(_onRetryRequested);
    on<TourStopRequested>(_onStopRequested);
    on<_TourRobotEventReceived>(_onRobotEvent);
    _subscription = _robot.events.listen(
      (event) => add(_TourRobotEventReceived(event)),
    );
  }

  final RobotController _robot;
  final TourRepository _tours;
  final String tourKey;
  late final StreamSubscription<RobotEvent> _subscription;
  late SequenceTracker _tracker = SequenceTracker(tourKey);

  Future<void> _onStarted(TourStarted event, Emitter<TourState> emit) async {
    final tour = await _tours.getTour(tourKey);
    if (tour == null) {
      emit(state.copyWith(phase: TourPhase.notFound));
      return;
    }
    emit(
      state.copyWith(
        phase: TourPhase.playing,
        tour: tour,
        totalSteps: tour.stepCount,
      ),
    );
    await _play();
  }

  Future<void> _play() {
    _tracker = SequenceTracker(tourKey);
    return _robot.playSequence(tourKey);
  }

  Future<void> _onFinishRequested(
    TourFinishRequested event,
    Emitter<TourState> emit,
  ) async {
    await _robot.stopSequence();
    emit(state.copyWith(phase: TourPhase.finished, progress: 1));
  }

  Future<void> _onRetryRequested(
    TourRetryRequested event,
    Emitter<TourState> emit,
  ) async {
    if (state.phase != TourPhase.failed) return;
    emit(state.copyWith(phase: TourPhase.playing, step: 0, progress: 0));
    await _play();
  }

  Future<void> _onStopRequested(
    TourStopRequested event,
    Emitter<TourState> emit,
  ) async {
    await _robot.stopSequence();
    emit(state.copyWith(phase: TourPhase.stopped));
  }

  void _onRobotEvent(_TourRobotEventReceived event, Emitter<TourState> emit) {
    if (state.phase != TourPhase.playing || !_tracker.apply(event.event)) {
      return;
    }
    switch (_tracker.phase) {
      case SequencePhase.waiting || SequencePhase.playing:
        emit(
          state.copyWith(
            step: _tracker.step,
            totalSteps: _tracker.totalSteps > 0
                ? _tracker.totalSteps
                : state.totalSteps,
            progress: _tracker.progress,
          ),
        );
      case SequencePhase.finished:
        emit(state.copyWith(phase: TourPhase.finished, progress: 1));
      case SequencePhase.failed:
        emit(state.copyWith(phase: TourPhase.failed));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
