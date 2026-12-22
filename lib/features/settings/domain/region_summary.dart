import 'package:equatable/equatable.dart';

import '../../place/domain/place.dart';
import '../../place/domain/region.dart';
import '../../tour/domain/tour.dart';

/// 지역 하나와 그 지역의 장소·투어 수. 지역 선택 화면의 한 줄이다.
class RegionSummary extends Equatable {
  const RegionSummary({
    required this.name,
    this.placeCount = 0,
    this.tourCount = 0,
  });

  final String name;
  final int placeCount;
  final int tourCount;

  /// 줄 오른쪽 설명(예: `장소 8곳, 투어 2개`). 투어가 없으면 장소만 쓴다.
  String get summary =>
      ['장소 $placeCount곳', if (tourCount > 0) '투어 $tourCount개'].join(', ');

  /// 장소와 투어의 지역 태그를 모아 지역 목록(층 순서)을 만든다.
  static List<RegionSummary> collect(List<Place> places, List<Tour> tours) {
    final placeCounts = <String, int>{};
    final tourCounts = <String, int>{};
    for (final p in places) {
      for (final r in p.regions) {
        placeCounts[r] = (placeCounts[r] ?? 0) + 1;
      }
    }
    for (final t in tours) {
      for (final r in t.regions) {
        tourCounts[r] = (tourCounts[r] ?? 0) + 1;
      }
    }
    final names = {...placeCounts.keys, ...tourCounts.keys}.toList()
      ..sort(Regions.compare);
    return [
      for (final n in names)
        RegionSummary(
          name: n,
          placeCount: placeCounts[n] ?? 0,
          tourCount: tourCounts[n] ?? 0,
        ),
    ];
  }

  @override
  List<Object?> get props => [name, placeCount, tourCount];
}
