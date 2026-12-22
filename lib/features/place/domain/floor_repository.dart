import 'floor.dart';

/// 안내 지도의 층 저장소. temi 센터에 등록된 지도를 층으로 읽는다.
abstract interface class FloorRepository {
  /// 지도가 있는 층 목록(낮은 층부터). 로봇이 준비되지 않았으면 빈 목록.
  Future<List<Floor>> getFloors();

  /// [floor]의 지도를 불러온다. 지도가 없는 층이면 아무것도 하지 않는다.
  Future<void> selectFloor(Floor floor);
}
