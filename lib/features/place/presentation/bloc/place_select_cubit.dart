import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../settings/domain/app_settings_repository.dart';
import '../../domain/place_repository.dart';
import '../../domain/region.dart';
import 'place_select_state.dart';

/// 장소 선택 화면: 설정에서 고른 지역의 장소를 불러오고, 검색어로 거른다.
class PlaceSelectCubit extends Cubit<PlaceSelectState> {
  PlaceSelectCubit(this._places, this._settings)
    : super(const PlaceSelectState());

  final PlaceRepository _places;
  final AppSettingsRepository _settings;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true));
    final region = (await _settings.load()).region;
    final places = await _places.getPlaces();
    emit(
      state.copyWith(
        isLoading: false,
        places: [
          for (final p in places)
            if (Regions.isVisible(p.regions, region)) p,
        ],
      ),
    );
  }

  void search(String query) => emit(state.copyWith(query: query));
}
