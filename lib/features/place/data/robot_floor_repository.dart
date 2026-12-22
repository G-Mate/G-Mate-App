import '../../../core/robot/robot_controller.dart';
import '../domain/floor.dart';
import '../domain/floor_repository.dart';

/// temi 센터에 등록된 지도를 층으로 읽는 저장소. 지도 이름이 층 표기("1floor", "2층")일 때만 층이 된다.
class RobotFloorRepository implements FloorRepository {
  const RobotFloorRepository(this._robot);

  final RobotController _robot;

  @override
  Future<List<Floor>> getFloors() async {
    if (!await _robot.isReady()) return const [];
    final floors = <Floor>[];
    for (final map in await _robot.getMaps()) {
      final label = Floor.labelOf(map.name);
      if (label != null) floors.add(Floor(label: label, mapId: map.id));
    }
    floors.sort((a, b) => Floor.compareLabels(a.label, b.label));
    return floors;
  }

  @override
  Future<void> selectFloor(Floor floor) async {
    final mapId = floor.mapId;
    if (mapId != null) await _robot.loadMap(mapId);
  }
}
