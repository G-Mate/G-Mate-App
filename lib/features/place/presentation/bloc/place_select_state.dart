import 'package:equatable/equatable.dart';

import '../../domain/place.dart';

class PlaceSelectState extends Equatable {
  const PlaceSelectState({
    this.isLoading = true,
    this.places = const [],
    this.query = '',
  });

  final bool isLoading;

  /// 설정에서 고른 지역의 장소. 지역이 전체이면 모든 장소.
  final List<Place> places;
  final String query;

  /// 지역의 장소 중 검색어와 맞는 것.
  List<Place> get visiblePlaces => [
    for (final p in places)
      if (p.matches(query)) p,
  ];

  PlaceSelectState copyWith({
    bool? isLoading,
    List<Place>? places,
    String? query,
  }) => PlaceSelectState(
    isLoading: isLoading ?? this.isLoading,
    places: places ?? this.places,
    query: query ?? this.query,
  );

  @override
  List<Object?> get props => [isLoading, places, query];
}
