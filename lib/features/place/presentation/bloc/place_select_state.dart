import 'package:equatable/equatable.dart';

import '../../domain/floor.dart';
import '../../domain/place.dart';

class PlaceSelectState extends Equatable {
  const PlaceSelectState({
    this.isLoading = true,
    this.places = const [],
    this.floors = const [],
    this.selectedFloor,
    this.area = PlaceArea.indoor,
    this.query = '',
  });

  final bool isLoading;
  final List<Place> places;

  /// 고를 수 있는 층(낮은 층부터). 지도가 등록된 층과 장소 태그에 나온 층이다.
  final List<Floor> floors;

  /// 지금 고른 층. 층이 하나도 없으면 null이고 장소를 층으로 거르지 않는다.
  final Floor? selectedFloor;

  /// 지금 고른 실내·실외.
  final PlaceArea area;
  final String query;

  /// 고른 층에 있는 장소. 층 태그가 없는 장소는 어느 층에서나 보인다.
  List<Place> get floorPlaces => [
    for (final p in places)
      if (selectedFloor == null ||
          p.floor == null ||
          p.floor == selectedFloor!.label)
        p,
  ];

  /// 고른 층, 실내·실외의 장소. 실내·실외 태그가 없는 장소는 양쪽에서 다 보인다.
  List<Place> get scopedPlaces => [
    for (final p in floorPlaces)
      if (p.area == null || p.area == area) p,
  ];

  /// 고른 층, 실내·실외의 장소 중 검색어와 맞는 것.
  List<Place> get visiblePlaces => [
    for (final p in scopedPlaces)
      if (p.matches(query)) p,
  ];

  /// [area]에 보일 장소가 있는지.
  bool hasPlacesIn(PlaceArea area) =>
      floorPlaces.any((p) => p.area == null || p.area == area);

  PlaceSelectState copyWith({
    bool? isLoading,
    List<Place>? places,
    List<Floor>? floors,
    Floor? selectedFloor,
    PlaceArea? area,
    String? query,
  }) => PlaceSelectState(
    isLoading: isLoading ?? this.isLoading,
    places: places ?? this.places,
    floors: floors ?? this.floors,
    selectedFloor: selectedFloor ?? this.selectedFloor,
    area: area ?? this.area,
    query: query ?? this.query,
  );

  @override
  List<Object?> get props => [
    isLoading,
    places,
    floors,
    selectedFloor,
    area,
    query,
  ];
}
