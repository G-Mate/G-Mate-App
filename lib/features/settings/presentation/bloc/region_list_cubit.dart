import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../place/domain/place_repository.dart';
import '../../../tour/domain/tour_repository.dart';
import '../../domain/region_summary.dart';

/// 지역 선택 화면: 센터의 장소·투어 시퀀스 태그로 지역 목록을 만든다.
class RegionListCubit extends Cubit<RegionListState> {
  RegionListCubit(this._places, this._tours) : super(const RegionListState());

  final PlaceRepository _places;
  final TourRepository _tours;

  Future<void> load() async {
    emit(const RegionListState());
    final places = await _places.getPlaces();
    final tours = await _tours.getTours();
    emit(
      RegionListState(
        isLoading: false,
        regions: RegionSummary.collect(places, tours),
        placeTotal: places.length,
        tourTotal: tours.length,
      ),
    );
  }
}

class RegionListState extends Equatable {
  const RegionListState({
    this.isLoading = true,
    this.regions = const [],
    this.placeTotal = 0,
    this.tourTotal = 0,
  });

  final bool isLoading;

  /// 센터 태그에서 찾은 지역(층 순서). 하나도 없으면 비어 있고 '전체'만 고를 수 있다.
  final List<RegionSummary> regions;

  /// 모든 지역의 장소·투어 수. '전체' 줄에 보인다.
  final int placeTotal;
  final int tourTotal;

  @override
  List<Object?> get props => [isLoading, regions, placeTotal, tourTotal];
}
