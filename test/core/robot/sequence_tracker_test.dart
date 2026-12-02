import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/robot_event.dart';
import 'package:g_mate/core/robot/sequence_tracker.dart';

void main() {
  const status = SequenceStatusChanged.new;

  test('재생 전에 온 IDLE은 끝으로 보지 않는다', () {
    final tracker = SequenceTracker('a');

    expect(
      tracker.apply(status(sequenceId: 'a', status: SequenceStatus.idle)),
      isFalse,
    );
    expect(tracker.phase, SequencePhase.waiting);
  });

  test('준비 → 단계 → IDLE 순서로 재생이 끝난다', () {
    final tracker = SequenceTracker('a');

    tracker.apply(status(sequenceId: 'a', status: SequenceStatus.preparing));
    expect(tracker.phase, SequencePhase.playing);
    expect(tracker.progress, SequenceTracker.startedProgress);

    tracker.apply(
      const SequenceStepChanged(sequenceId: 'a', step: 2, totalSteps: 4),
    );
    expect(tracker.step, 2);
    expect(tracker.progress, 0.5);

    tracker.apply(status(sequenceId: 'a', status: SequenceStatus.idle));
    expect(tracker.phase, SequencePhase.finished);
    expect(tracker.progress, 1);
  });

  test('마지막 단계라도 끝나기 전에는 진행이 가득 차지 않는다', () {
    final tracker = SequenceTracker('a')
      ..apply(
        const SequenceStepChanged(sequenceId: 'a', step: 4, totalSteps: 4),
      );

    expect(tracker.progress, SequenceTracker.maxPlayingProgress);
  });

  test('오류는 failed로 알린다', () {
    final tracker = SequenceTracker('a')
      ..apply(status(sequenceId: 'a', status: SequenceStatus.error));

    expect(tracker.phase, SequencePhase.failed);
  });

  test('다른 시퀀스의 이벤트는 무시한다', () {
    final tracker = SequenceTracker('a');

    expect(
      tracker.apply(status(sequenceId: 'b', status: SequenceStatus.playing)),
      isFalse,
    );
    expect(tracker.phase, SequencePhase.waiting);
  });
}
