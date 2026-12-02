import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_event.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';

const _sequence = RobotSequence(
  id: 'seq-1',
  name: '과학실',
  tags: [placeSequenceTag],
  stepCount: 2,
);

void main() {
  late FakeRobotController robot;

  setUp(() {
    robot = FakeRobotController(
      sequences: const [
        _sequence,
        RobotSequence(id: 'seq-2', name: '첫 방문 코스', tags: [tourSequenceTag]),
      ],
      stepDelay: Duration.zero,
    );
  });

  tearDown(() => robot.dispose());

  test('태그가 맞는 시퀀스만 돌려준다', () async {
    expect(await robot.getSequences(tag: placeSequenceTag), [_sequence]);
    expect(await robot.getSequences(tag: '없는 태그'), isEmpty);
  });

  test('시퀀스를 재생하면 준비·재생·단계·IDLE을 순서대로 보낸다', () async {
    final events = robot.events.take(5).toList();

    await robot.playSequence('seq-1');

    expect(await events, const [
      SequenceStatusChanged(
        sequenceId: 'seq-1',
        status: SequenceStatus.preparing,
      ),
      SequenceStatusChanged(
        sequenceId: 'seq-1',
        status: SequenceStatus.playing,
      ),
      SequenceStepChanged(sequenceId: 'seq-1', step: 1, totalSteps: 2),
      SequenceStepChanged(sequenceId: 'seq-1', step: 2, totalSteps: 2),
      SequenceStatusChanged(sequenceId: 'seq-1', status: SequenceStatus.idle),
    ]);
  });

  test('없는 시퀀스를 재생하면 오류를 보낸다', () async {
    final first = robot.events.first;

    await robot.playSequence('unknown');

    expect(
      await first,
      const SequenceStatusChanged(
        sequenceId: 'unknown',
        status: SequenceStatus.error,
      ),
    );
  });

  test('재생 중에 멈추면 IDLE을 보낸다', () async {
    final slow = FakeRobotController(
      sequences: const [_sequence],
      stepDelay: const Duration(seconds: 5),
    );
    addTearDown(slow.dispose);
    final idle = slow.events
        .where(
          (e) => e is SequenceStatusChanged && e.status == SequenceStatus.idle,
        )
        .first;

    await slow.playSequence('seq-1');
    await slow.stopSequence();

    expect(
      await idle,
      const SequenceStatusChanged(
        sequenceId: 'seq-1',
        status: SequenceStatus.idle,
      ),
    );
  });
}
