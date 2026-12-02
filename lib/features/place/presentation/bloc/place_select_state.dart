import 'package:equatable/equatable.dart';

import '../../domain/place.dart';

class PlaceSelectState extends Equatable {
  const PlaceSelectState({
    this.isLoading = true,
    this.places = const [],
    this.query = '',
  });

  final bool isLoading;
  final List<Place> places;
  final String query;

  /// 검색어로 거른 장소.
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
