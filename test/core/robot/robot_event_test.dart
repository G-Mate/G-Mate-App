import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/robot_event.dart';

void main() {
  test('채널 Map을 시퀀스 상태·단계 이벤트로 바꾼다', () {
    expect(
      RobotEvent.fromMap({
        'type': 'sequenceStatus',
        'id': 'seq-1',
        'status': 'idle',
      }),
      const SequenceStatusChanged(
        sequenceId: 'seq-1',
        status: SequenceStatus.idle,
      ),
    );
    expect(
      RobotEvent.fromMap({
        'type': 'sequenceStep',
        'id': 'seq-1',
        'step': 2,
        'totalSteps': 5,
      }),
      const SequenceStepChanged(sequenceId: 'seq-1', step: 2, totalSteps: 5),
    );
  });

  test('모르는 타입이나 상태는 null을 돌려준다', () {
    expect(RobotEvent.fromMap({'type': 'unknown'}), isNull);
    expect(
      RobotEvent.fromMap({
        'type': 'ttsStatus',
        'text': '안녕하세요',
        'status': 'weird',
      }),
      isNull,
    );
  });
}
