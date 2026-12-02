import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/robot/robot_controller.dart';
import '../../../../core/robot/robot_event.dart';
import '../../../../core/robot/sequence_tracker.dart';
import '../../../place/domain/place.dart';
import '../../../place/domain/place_repository.dart';

part 'guide_event.dart';
part 'guide_state.dart';

/// 길 안내 한 번: 장소의 "이동" 시퀀스를 재생하고 끝나면 도착으로 넘어간다.
///
/// 이동과 안내 멘트는 시퀀스가 하므로, 이 Bloc은 재생을 시작·멈추고 temi가 알려 주는
/// 재생 상태와 단계로 진행 정도를 보여 주기만 한다.
/// 장소 확인에서 넘어올 때는 이미 불러온 장소를 [initialPlace]로 받아 첫
/// 화면부터 지도를 그린다 (평면도 Hero가 이어지려면 첫 프레임에 지도가 있어야 한다).
class GuideBloc extends Bloc<GuideEvent, GuideState> {
  GuideBloc({
    required RobotController robot,
    required PlaceRepository places,
    required this.placeKey,
    Place? initialPlace,
  }) : _robot = robot,
       _places = places,
       super(GuideState(place: initialPlace)) {
    on<GuideStarted>(_onStarted);
    on<GuideStopRequested>(_onStopRequested);
    on<GuideRetryRequested>(_onRetryRequested);
    on<GuideCompleteRequested>(_onCompleteRequested);
    on<_GuideRobotEventReceived>(_onRobotEvent);
    _subscription = _robot.events.listen(
      (event) => add(_GuideRobotEventReceived(event)),
    );
  }

  final RobotController _robot;
  final PlaceRepository _places;
  final String placeKey;
  late final StreamSubscription<RobotEvent> _subscription;
  late SequenceTracker _tracker = SequenceTracker(placeKey);

  Future<void> _onStarted(GuideStarted event, Emitter<GuideState> emit) async {
    final place = await _places.getPlace(placeKey);
    if (place == null) {
      emit(state.copyWith(phase: GuidePhase.notFound));
      return;
    }
    emit(state.copyWith(phase: GuidePhase.moving, place: place, progress: 0));
    await _play();
  }

  Future<void> _play() {
    _tracker = SequenceTracker(placeKey);
    return _robot.playSequence(placeKey);
  }

  Future<void> _onStopRequested(
    GuideStopRequested event,
    Emitter<GuideState> emit,
  ) async {
    await _robot.stopSequence();
    emit(state.copyWith(phase: GuidePhase.stopped));
  }

  /// temi가 끝을 알리지 못해도 방문객이 도착을 확인하면 넘어간다.
  Future<void> _onCompleteRequested(
    GuideCompleteRequested event,
    Emitter<GuideState> emit,
  ) async {
    await _robot.stopSequence();
    emit(state.copyWith(phase: GuidePhase.arrived, progress: 1));
  }

  Future<void> _onRetryRequested(
    GuideRetryRequested event,
    Emitter<GuideState> emit,
  ) async {
    emit(state.copyWith(phase: GuidePhase.moving, progress: 0));
    await _play();
  }

  void _onRobotEvent(_GuideRobotEventReceived event, Emitter<GuideState> emit) {
    if (state.phase != GuidePhase.moving || !_tracker.apply(event.event)) {
      return;
    }
    switch (_tracker.phase) {
      case SequencePhase.waiting || SequencePhase.playing:
        emit(state.copyWith(progress: _tracker.progress));
      case SequencePhase.finished:
        emit(state.copyWith(phase: GuidePhase.arrived, progress: 1));
      case SequencePhase.failed:
        emit(state.copyWith(phase: GuidePhase.failed));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
