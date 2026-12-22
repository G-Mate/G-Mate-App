import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../place/domain/region.dart';
import '../../../settings/domain/app_settings_repository.dart';
import '../../domain/tour.dart';
import '../../domain/tour_repository.dart';

/// 투어 코스 선택: 설정에서 고른 지역의 코스 목록을 불러온다.
class TourSelectCubit extends Cubit<TourSelectState> {
  TourSelectCubit(this._tours, this._settings) : super(const TourSelectState());

  final TourRepository _tours;
  final AppSettingsRepository _settings;

  Future<void> load() async {
    emit(const TourSelectState());
    final region = (await _settings.load()).region;
    final tours = await _tours.getTours();
    emit(
      TourSelectState(
        isLoading: false,
        tours: [
          for (final t in tours)
            if (Regions.isVisible(t.regions, region)) t,
        ],
      ),
    );
  }
}

class TourSelectState extends Equatable {
  const TourSelectState({this.isLoading = true, this.tours = const []});

  final bool isLoading;
  final List<Tour> tours;

  @override
  List<Object?> get props => [isLoading, tours];
}
