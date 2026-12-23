import '../../../core/robot/robot_controller.dart';
import '../../../core/robot/robot_sequence.dart';
import '../domain/tour.dart';
import '../domain/tour_repository.dart';

/// 센터의 "투어" 시퀀스를 투어 코스로 읽는 저장소.
class SequenceTourRepository implements TourRepository {
  const SequenceTourRepository(this._robot);

  final RobotController _robot;

  @override
  Future<List<Tour>> getTours() async {
    if (!await _robot.isReady()) return const [];
    final sequences = await _robot.getSequences(tag: tourSequenceTag);
    final zones = await _robot.getZoneMap();
    return [for (final s in sequences) Tour.fromSequence(s, zones: zones)];
  }

  @override
  Future<Tour?> getTour(String key) async {
    for (final tour in await getTours()) {
      if (tour.key == key) return tour;
    }
    return null;
  }
}
