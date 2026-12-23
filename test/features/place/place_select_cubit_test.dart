import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/place/data/sequence_place_repository.dart';
import 'package:g_mate/features/place/presentation/bloc/place_select_cubit.dart';
import 'package:g_mate/features/place/presentation/bloc/place_select_state.dart';
import 'package:g_mate/features/settings/data/in_memory_app_settings_repository.dart';
import 'package:g_mate/features/settings/domain/app_settings.dart';

List<String> _names(PlaceSelectState s) => [
  for (final p in s.visiblePlaces) p.name,
];

final _sequences = [
  RobotSequence(id: 'a', name: '교무실', tags: [placeSequenceTag, '1층', '실내']),
  RobotSequence(id: 'b', name: '운동장', tags: [placeSequenceTag, '1층', '실외']),
  RobotSequence(id: 'c', name: '음악실', tags: [placeSequenceTag, '2층']),
  RobotSequence(id: 'd', name: '현관', tags: [placeSequenceTag]),
];

PlaceSelectCubit _cubit({List<RobotSequence>? sequences, String? region}) =>
    PlaceSelectCubit(
      SequencePlaceRepository(
        FakeRobotController(sequences: sequences ?? _sequences),
      ),
      InMemoryAppSettingsRepository(AppSettings(region: region)),
    );

void main() {
  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '지역을 정하지 않으면(전체) 모든 장소가 보인다',
    build: _cubit,
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(_names(cubit.state), ['교무실', '운동장', '음악실', '현관']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '고른 지역의 장소만 보이고, 지역 태그가 없는 장소는 어디서나 보인다',
    build: () => _cubit(region: '1층 내부'),
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(_names(cubit.state), ['교무실', '현관']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '1층 외부를 고르면 외부 장소만 보인다',
    build: () => _cubit(region: '1층 외부'),
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(_names(cubit.state), ['운동장', '현관']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '검색어는 이름과 설명에서 띄어쓰기 없이 찾는다',
    build: () => PlaceSelectCubit(
      SequencePlaceRepository(FakeRobotController()),
      InMemoryAppSettingsRepository(),
    ),
    act: (cubit) async {
      await cubit.load();
      cubit.search('책을 읽 고');
    },
    verify: (cubit) => expect(_names(cubit.state), ['도서관']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '시퀀스가 없으면 빈 목록이다',
    build: () => _cubit(sequences: []),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.places, isEmpty);
    },
  );
}
