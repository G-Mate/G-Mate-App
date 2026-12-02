import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/features/place/data/sequence_place_repository.dart';
import 'package:g_mate/features/place/presentation/bloc/place_select_cubit.dart';
import 'package:g_mate/features/place/presentation/bloc/place_select_state.dart';

List<String> _names(PlaceSelectState s) => [
  for (final p in s.visiblePlaces) p.name,
];

PlaceSelectCubit _cubit() =>
    PlaceSelectCubit(SequencePlaceRepository(FakeRobotController()));

void main() {
  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '"이동" 시퀀스만 장소로 보인다',
    build: _cubit,
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(_names(cubit.state), ['과학실', '도서관', '교무실']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '검색어는 이름과 설명에서 띄어쓰기 없이 찾는다',
    build: _cubit,
    act: (cubit) async {
      await cubit.load();
      cubit.search('책을 읽 고');
    },
    verify: (cubit) => expect(_names(cubit.state), ['도서관']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '시퀀스가 없으면 빈 목록이다',
    build: () => PlaceSelectCubit(
      SequencePlaceRepository(FakeRobotController(sequences: const [])),
    ),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.places, isEmpty);
    },
  );
}
