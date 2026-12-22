import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/floor.dart';
import '../../domain/floor_repository.dart';
import '../../domain/place.dart';
import '../../domain/place_repository.dart';
import 'place_select_state.dart';

/// 장소 선택 화면: 층·장소 목록을 불러오고, 층과 실내·실외, 검색어로 거른다.
class PlaceSelectCubit extends Cubit<PlaceSelectState> {
  PlaceSelectCubit(this._places, this._floors)
    : super(const PlaceSelectState());

  final PlaceRepository _places;
  final FloorRepository _floors;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true));
    final places = await _places.getPlaces();
    final floors = await _loadFloors(places);
    final selected = floors.contains(state.selectedFloor)
        ? state.selectedFloor
        : floors.firstOrNull;
    final loaded = state.copyWith(
      places: places,
      floors: floors,
      selectedFloor: selected,
    );
    emit(loaded.copyWith(isLoading: false, area: _startArea(loaded)));
  }

  /// [floor] 층을 고른다. 그 층의 지도가 있으면 temi에 불러오게 한다.
  Future<void> selectFloor(Floor floor) async {
    if (floor == state.selectedFloor) return;
    final selected = state.copyWith(selectedFloor: floor);
    emit(selected.copyWith(area: _startArea(selected)));
    try {
      await _floors.selectFloor(floor);
    } on Object {
      // 지도를 바꾸지 못해도 장소 목록은 그 층으로 보여 준다.
    }
  }

  void selectArea(PlaceArea area) => emit(state.copyWith(area: area));

  void search(String query) => emit(state.copyWith(query: query));

  /// 지도가 있는 층에 장소 태그에만 나온 층을 더해 낮은 층부터 돌려준다.
  Future<List<Floor>> _loadFloors(List<Place> places) async {
    List<Floor> mapped;
    try {
      mapped = await _floors.getFloors();
    } on Object {
      mapped = const [];
    }
    final labels = {for (final f in mapped) f.label};
    final all = [...mapped];
    for (final place in places) {
      final label = place.floor;
      if (label != null && labels.add(label)) all.add(Floor(label: label));
    }
    all.sort((a, b) => Floor.compareLabels(a.label, b.label));
    return all;
  }

  /// 실내에 보일 장소가 없고 실외에는 있으면 실외부터, 아니면 실내부터 보여 준다.
  PlaceArea _startArea(PlaceSelectState s) =>
      !s.hasPlacesIn(PlaceArea.indoor) && s.hasPlacesIn(PlaceArea.outdoor)
      ? PlaceArea.outdoor
      : PlaceArea.indoor;
}
