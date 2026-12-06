import 'package:equatable/equatable.dart';

/// temi `OnSequencePlayStatusChangedListener`의 시퀀스 재생 상태.
enum SequenceStatus { idle, preparing, playing, error }

/// temi `TtsListener`의 음성 출력 상태.
enum TtsStatus { started, completed, error, cancelled }

/// temi `OnConversationStatusChangedListener`의 대화 상태.
enum ConversationStatus { idle, listening, thinking, speaking }

/// 로봇이 보내는 이벤트. 화면은 이 타입만 보고, 채널 Map 형식은 몰라도 된다.
sealed class RobotEvent extends Equatable {
  const RobotEvent();

  /// 채널로 받은 `{"type": ...}` Map을 이벤트로 바꾼다. 모르는 타입은 null.
  static RobotEvent? fromMap(Map<Object?, Object?> map) {
    switch (map['type']) {
      case 'robotReady':
        return RobotReadyChanged(isReady: map['isReady']! as bool);
      case 'sequenceStatus':
        final status = SequenceStatus.values.asNameMap()[map['status']];
        if (status == null) return null;
        return SequenceStatusChanged(
          sequenceId: map['id']! as String,
          status: status,
        );
      case 'sequenceStep':
        return SequenceStepChanged(
          sequenceId: map['id']! as String,
          step: map['step']! as int,
          totalSteps: map['totalSteps']! as int,
        );
      case 'position':
        return PositionChanged(
          x: (map['x']! as num).toDouble(),
          y: (map['y']! as num).toDouble(),
          yaw: (map['yaw']! as num).toDouble(),
        );
      case 'ttsStatus':
        final status = TtsStatus.values.asNameMap()[map['status']];
        if (status == null) return null;
        return TtsStatusChanged(text: map['text']! as String, status: status);
      case 'asrResult':
        return AsrResultReceived(map['text']! as String);
      case 'conversationStatus':
        final status = ConversationStatus.values.asNameMap()[map['status']];
        if (status == null) return null;
        return ConversationStatusChanged(status);
    }
    return null;
  }
}

final class RobotReadyChanged extends RobotEvent {
  const RobotReadyChanged({required this.isReady});

  final bool isReady;

  @override
  List<Object?> get props => [isReady];
}

/// 시퀀스 재생 상태가 바뀜. 재생이 끝나면 [SequenceStatus.idle]이 온다.
final class SequenceStatusChanged extends RobotEvent {
  const SequenceStatusChanged({required this.sequenceId, required this.status});

  final String sequenceId;
  final SequenceStatus status;

  @override
  List<Object?> get props => [sequenceId, status];
}

/// 시퀀스가 [step]번째 단계로 넘어감 (1부터, 전체는 [totalSteps]).
final class SequenceStepChanged extends RobotEvent {
  const SequenceStepChanged({
    required this.sequenceId,
    required this.step,
    required this.totalSteps,
  });

  final String sequenceId;
  final int step;
  final int totalSteps;

  @override
  List<Object?> get props => [sequenceId, step, totalSteps];
}

/// 로봇의 현재 위치. [x], [y]는 지도 기준 미터, [yaw]는 바라보는 방향(라디안)이다.
final class PositionChanged extends RobotEvent {
  const PositionChanged({required this.x, required this.y, required this.yaw});

  final double x;
  final double y;
  final double yaw;

  @override
  List<Object?> get props => [x, y, yaw];
}

final class TtsStatusChanged extends RobotEvent {
  const TtsStatusChanged({required this.text, required this.status});

  final String text;
  final TtsStatus status;

  @override
  List<Object?> get props => [text, status];
}

/// 방문객이 한 말을 알아들은 결과 (temi `AsrListener`).
final class AsrResultReceived extends RobotEvent {
  const AsrResultReceived(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

final class ConversationStatusChanged extends RobotEvent {
  const ConversationStatusChanged(this.status);

  final ConversationStatus status;

  @override
  List<Object?> get props => [status];
}
