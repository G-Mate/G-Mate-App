import '../../../core/robot/robot_sequence.dart';
import '../../../core/robot/robot_zones.dart';
import 'floor.dart';

/// 지역: 센터 시퀀스 태그에서 `이동`, `투어`, `장소:…`를 뺀 것. 예: `1층 내부`, `1층 외부`.
///
/// 층 태그(`1층`)와 실내·실외 태그(`실내`, `실외`)가 함께 있으면 하나로 합친다.
/// `1층` + `실내` → `1층 내부`, `1층` + `실외` → `1층 외부`.
/// 센터 지도에 zone이 있으면 zone이 먼저다([fromZones]). zone을 못 읽거나 장소가 어느
/// zone에도 없으면 태그로 나눈다.
abstract final class Regions {
  /// 모든 지역의 장소와 투어를 보이는 선택. 저장할 때는 null로 둔다.
  static const all = '전체';

  static const _indoorSuffix = '내부';
  static const _outdoorSuffix = '외부';

  /// [tags]에서 만든 지역들. 겹치는 것은 한 번만 담고 태그 순서를 지킨다.
  static List<String> fromTags(Iterable<String> tags) {
    final rest = [
      for (final t in tags.map((t) => t.trim()))
        if (t.isNotEmpty &&
            t != placeSequenceTag &&
            t != tourSequenceTag &&
            !t.startsWith(placeTagPrefix))
          t,
    ];
    final floor = Floor.fromTags(rest);
    final area = PlaceArea.fromTags(rest);
    final regions = <String>[];
    var merged = false;
    for (final tag in rest) {
      final isFloor = floor != null && Floor.labelOf(tag) == floor;
      final isArea = area != null && tag == area.label;
      if (floor != null && area != null && (isFloor || isArea)) {
        if (!merged) {
          merged = true;
          final suffix = area == PlaceArea.indoor
              ? _indoorSuffix
              : _outdoorSuffix;
          regions.add('$floor $suffix');
        }
      } else {
        regions.add(isFloor ? floor : tag);
      }
    }
    return regions.toSet().toList();
  }

  /// 위치 이름들([locationNames])이 모두 같은 zone 안이면 그 zone의 지역(예: `1층 내부`).
  /// 위치를 못 찾았거나 zone이 서로 다르거나 zone이 없으면 null이라 호출한 쪽이 태그로 대신한다.
  ///
  /// 지역 이름은 층 + zone 이름이다. 층은 지도 이름에서 읽고(없으면 [tags]의 층 태그),
  /// zone 이름이 `1층 내부`처럼 층을 이미 포함하면 그대로 쓴다.
  static List<String>? fromZones(
    RobotZoneMap map,
    Iterable<String> locationNames, {
    Iterable<String> tags = const [],
  }) {
    if (!map.hasZones) return null;
    String? zone;
    var count = 0;
    for (final name in locationNames) {
      final found = map.zoneOf(name);
      if (found == null || (zone != null && found != zone)) return null;
      zone = found;
      count++;
    }
    if (zone == null || count == 0) return null;
    if (floorOf(zone) != null) return [zone];
    final floor = Floor.labelOf(map.mapName) ?? Floor.fromTags(tags);
    return [floor == null ? zone : '$floor $zone'];
  }

  /// 지역 이름 앞의 층 표기(예: `1층 내부` → `1층`). 층으로 시작하지 않으면 null.
  static String? floorOf(String region) {
    final first = region.trim().split(RegExp(r'\s+')).first;
    return Floor.labelOf(first);
  }

  /// [selected] 지역에서 [regions]를 가진 장소·투어가 보이는지.
  /// 고른 지역이 없으면(전체) 모두 보이고, 지역 태그가 하나도 없는 것은 어느 지역에서나 보인다.
  static bool isVisible(List<String> regions, String? selected) {
    if (selected == null || regions.isEmpty) return true;
    final floor = floorOf(selected);
    return regions.contains(selected) ||
        (floor != null && regions.contains(floor));
  }

  /// 지역 순서: 층 순서(지하, 1층, 2층…) 다음 이름 순. 층 표기가 아닌 지역은 뒤로.
  static int compare(String a, String b) {
    final fa = floorOf(a);
    final fb = floorOf(b);
    if (fa != null && fb != null) {
      final byFloor = Floor.compareLabels(fa, fb);
      if (byFloor != 0) return byFloor;
    } else if (fa != null) {
      return -1;
    } else if (fb != null) {
      return 1;
    }
    return a.compareTo(b);
  }
}
