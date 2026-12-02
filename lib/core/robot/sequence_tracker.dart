import 'robot_event.dart';

/// 시퀀스 한 번 재생의 진행 상태.
enum SequencePhase {
  /// 재생을 시작했지만 temi가 아직 시작을 알리지 않음.
  waiting,

  /// 준비 중이거나 재생 중.
  playing,

  /// 끝까지 재생함.
  finished,

  /// temi가 오류를 알림.
  failed,
}

/// 재생을 시작한 시퀀스 하나의 temi 이벤트를 모아 진행 상태를 알려 준다.
///
/// 재생 전에 오는 IDLE(이전 재생이 끝났다는 알림)은 끝으로 보지 않는다.
/// 재생이 시작된 뒤에 IDLE이 와야 끝난 것이다.
class SequenceTracker {
  SequenceTracker(this.id);

  /// 지켜보는 시퀀스 id.
  final String id;

  SequencePhase phase = SequencePhase.waiting;

  /// 지금 단계 (1부터, 시작 전은 0).
  int step = 0;
  int totalSteps = 0;

  /// 재생을 시작했다고 알린 직후의 진행 정도.
  static const startedProgress = 0.05;

  /// 마지막 단계 직전 상태는 끝나기 전까지 이 값을 넘기지 않는다.
  static const maxPlayingProgress = 0.95;

  /// [event]가 이 시퀀스 것이면 상태를 바꾸고 true를 돌려준다.
  bool apply(RobotEvent event) {
    switch (event) {
      case SequenceStatusChanged(:final sequenceId, :final status)
          when sequenceId == id:
        switch (status) {
          case SequenceStatus.preparing || SequenceStatus.playing:
            if (phase == SequencePhase.waiting) phase = SequencePhase.playing;
          case SequenceStatus.error:
            phase = SequencePhase.failed;
          case SequenceStatus.idle:
            if (phase != SequencePhase.playing) return false;
            phase = SequencePhase.finished;
        }
        return true;
      case SequenceStepChanged(
            :final sequenceId,
            :final step,
            :final totalSteps,
          )
          when sequenceId == id:
        if (phase == SequencePhase.waiting) phase = SequencePhase.playing;
        this.step = step;
        this.totalSteps = totalSteps;
        return true;
      default:
        return false;
    }
  }

  /// 얼마나 재생했는지 (0~1). 단계 수를 알면 단계로, 모르면 시작했다는 것만 나타낸다.
  double get progress {
    switch (phase) {
      case SequencePhase.waiting || SequencePhase.failed:
        return 0;
      case SequencePhase.finished:
        return 1;
      case SequencePhase.playing:
        if (totalSteps <= 0) return startedProgress;
        return (step / totalSteps).clamp(startedProgress, maxPlayingProgress);
    }
  }
}
