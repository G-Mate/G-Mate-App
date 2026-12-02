import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/tour.dart';
import '../../domain/tour_repository.dart';

/// 코스 하나를 불러온다. 코스 확인·투어 끝 화면에서 쓴다.
class TourDetailCubit extends Cubit<TourDetailState> {
  TourDetailCubit({required TourRepository tours, required this.tourKey})
    : _tours = tours,
      super(const TourDetailState());

  final TourRepository _tours;
  final String tourKey;

  Future<void> load() async {
    emit(
      TourDetailState(isLoading: false, tour: await _tours.getTour(tourKey)),
    );
  }
}

class TourDetailState extends Equatable {
  const TourDetailState({this.isLoading = true, this.tour});

  final bool isLoading;

  /// 다 불러왔는데 null이면 없는 코스다.
  final Tour? tour;

  @override
  List<Object?> get props => [isLoading, tour];
}
