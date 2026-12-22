import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_map.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/place/data/robot_floor_repository.dart';
import 'package:g_mate/features/place/data/sequence_place_repository.dart';
import 'package:g_mate/features/place/domain/floor.dart';
import 'package:g_mate/features/place/presentation/bloc/place_select_cubit.dart';
import 'package:g_mate/features/place/presentation/bloc/place_select_state.dart';

List<String> _names(PlaceSelectState s) => [
  for (final p in s.visiblePlaces) p.name,
];

PlaceSelectCubit _cubit([FakeRobotController? robot]) {
  final r = robot ?? FakeRobotController();
  return PlaceSelectCubit(SequencePlaceRepository(r), RobotFloorRepository(r));
}

void main() {
  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '"이동" 시퀀스만 장소로 보이고 처음에는 1층 실내만 보인다',
    build: _cubit,
    act: (cubit) => cubit.load(),
    verify: (cubit) => expect(_names(cubit.state), ['과학실', '도서관', '교무실']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '센터 지도 이름에서 층을 만들고 1층을 고른다',
    build: _cubit,
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.floors, [
        const Floor(label: '1층', mapId: 'fake-map-1f'),
      ]);
      expect(cubit.state.selectedFloor?.label, '1층');
    },
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '실외를 고르면 실외 장소만 보인다',
    build: _cubit,
    act: (cubit) async {
      await cubit.load();
      cubit.selectArea(PlaceArea.outdoor);
    },
    verify: (cubit) => expect(_names(cubit.state), ['운동장']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '실내·실외 태그가 없는 장소는 양쪽에 보인다',
    build: () => _cubit(
      FakeRobotController(
        sequences: const [
          RobotSequence(id: 'a', name: '현관', tags: [placeSequenceTag]),
          RobotSequence(id: 'b', name: '체육관', tags: [placeSequenceTag, '실내']),
          RobotSequence(id: 'c', name: '주차장', tags: [placeSequenceTag, '실외']),
        ],
      ),
    ),
    act: (cubit) async {
      await cubit.load();
      cubit.selectArea(PlaceArea.outdoor);
    },
    verify: (cubit) => expect(_names(cubit.state), ['현관', '주차장']),
  );

  blocTest<PlaceSelectCubit, PlaceSelectState>(
    '고른 층의 장소만 보이고, 층을 고르면 그 층의 지도를 불러온다',
    build: () => _cubit(
      FakeRobotController(
        maps: const [
          RobotMap(id: 'm1', name: '1floor'),
          RobotMap(id: 'm2', name: '2층'),
        ],
        sequences: const [
          RobotSequence(
            id: 'a',
            name: '교무실',
            tags: [placeSequenceTag, '1층', '실내'],
          ),
          RobotSequence(
            id: 'b',
            name: '음악실',
            tags: [placeSequenceTag, '2층', '실내'],
          ),
        ],
      ),
    ),
    act: (cubit) async {
      await cubit.load();
      expect(_names(cubit.state), ['교무실']);
      await cubit.selectFloor(cubit.state.floors.last);
    },
    verify: (cubit) {
      expect(cubit.state.selectedFloor?.label, '2층');
      expect(_names(cubit.state), ['음악실']);
    },
  );

  test('층을 고르면 그 층의 지도 id를 로봇에 불러오게 한다', () async {
    final robot = FakeRobotController(
      maps: const [
        RobotMap(id: 'm1', name: '1floor'),
        RobotMap(id: 'm2', name: '2층'),
      ],
    );
    final cubit = _cubit(robot);
    await cubit.load();
    expect(robot.loadedMaps, isEmpty); // 처음 층은 지금 지도 그대로 쓴다.
    await cubit.selectFloor(cubit.state.floors.last);
    expect(robot.loadedMaps, ['m2']);
  });

  test('지도에 없는 층도 장소 태그에 나오면 층 목록에 낮은 층부터 들어간다', () async {
    final cubit = _cubit(
      FakeRobotController(
        maps: const [RobotMap(id: 'm1', name: '1floor')],
        sequences: const [
          RobotSequence(id: 'a', name: '음악실', tags: [placeSequenceTag, '3층']),
          RobotSequence(id: 'b', name: '교무실', tags: [placeSequenceTag, '1층']),
        ],
      ),
    );
    await cubit.load();
    expect([for (final f in cubit.state.floors) f.label], ['1층', '3층']);
  });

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
    build: () => _cubit(FakeRobotController(sequences: const [])),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.places, isEmpty);
    },
  );
}
