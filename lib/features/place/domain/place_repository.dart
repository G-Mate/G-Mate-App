import 'place.dart';

/// 안내할 수 있는 장소 저장소.
abstract interface class PlaceRepository {
  Future<List<Place>> getPlaces();

  /// [key] 장소. 없으면 null.
  Future<Place?> getPlace(String key);
}
