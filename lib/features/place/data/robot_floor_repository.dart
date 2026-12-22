import '../../../core/robot/robot_controller.dart';
import '../domain/floor.dart';
import '../domain/floor_repository.dart';

/// temi 센터에 등록된 지도를 층으로 읽는 저장소. 지도 이름이 층 표기("1floor", "2층")일 때만 층이 된다.
class RobotFloorRepository implements FloorRepository {
  RobotFloorRepository(this._robot);

  final RobotController _robot;

  /// 마지막으로 불러온 지도 id. 같은 지도를 다시 부르지 않으려고 둔다.
  String? _loadedMapId;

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
    if (mapId == null || mapId == _loadedMapId) return;
    await _robot.loadMap(mapId);
    _loadedMapId = mapId;
  }
}
