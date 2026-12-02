import '../../../core/floor_plan/first_floor_layout.dart';
import '../../../core/robot/robot_controller.dart';
import '../../../core/robot/robot_sequence.dart';
import '../domain/place.dart';
import '../domain/place_repository.dart';

/// 센터의 "이동" 시퀀스를 장소로 읽는 저장소.
///
/// 시퀀스는 temi에 저장돼 있어 오프라인에서도 읽힌다. 로봇이 아직 준비되지
/// 않았으면 빈 목록이다.
class SequencePlaceRepository implements PlaceRepository {
  const SequencePlaceRepository(this._robot);

  final RobotController _robot;

  @override
  Future<List<Place>> getPlaces() async {
    if (!await _robot.isReady()) return const [];
    final sequences = await _robot.getSequences(tag: placeSequenceTag);
    return [
      for (final s in sequences)
        Place.fromSequence(
          s,
          mapKey: FirstFloorLayout.roomKeyForName(Place.locationName(s)),
        ),
    ];
  }

  @override
  Future<Place?> getPlace(String key) async {
    for (final place in await getPlaces()) {
      if (place.key == key) return place;
    }
    return null;
  }
}
