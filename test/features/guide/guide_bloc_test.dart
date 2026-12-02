import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/guide/presentation/bloc/guide_bloc.dart';
import 'package:g_mate/features/place/data/sequence_place_repository.dart';
import 'package:g_mate/features/place/domain/place.dart';
import 'package:g_mate/features/place/domain/place_repository.dart';

const _principal = RobotSequence(
  id: 'seq-principal',
  name: '교장실',
  description: '교장 선생님이 계신 곳이에요.',
  tags: [placeSequenceTag],
  stepCount: 2,
);

void main() {
  late FakeRobotController robot;

  FakeRobotController fake({
    Duration stepDelay = const Duration(milliseconds: 10),
  }) =>
      FakeRobotController(sequences: const [_principal], stepDelay: stepDelay);

  setUp(() => robot = fake());
  tearDown(() => robot.dispose());

  GuideBloc build(String key) => GuideBloc(
    robot: robot,
    places: SequencePlaceRepository(robot),
    placeKey: key,
  );

  test('시퀀스를 재생하다 끝나면 arrived가 된다', () async {
    final bloc = build('seq-principal')..add(const GuideStarted());

    final moving = await bloc.stream.firstWhere(
      (s) => s.phase == GuidePhase.moving,
    );
    expect(moving.place?.name, '교장실');
    final arrived = await bloc.stream.firstWhere(
      (s) => s.phase == GuidePhase.arrived,
    );
    expect(arrived.progress, 1);
    await bloc.close();
  });

  test('단계가 바뀔 때마다 진행 정도가 커진다', () async {
    final bloc = build('seq-principal')..add(const GuideStarted());
    final progresses = <double>[];
    final sub = bloc.stream.listen((s) => progresses.add(s.progress));

    await bloc.stream.firstWhere((s) => s.phase == GuidePhase.arrived);
    await sub.cancel();

    expect(progresses, orderedEquals([...progresses]..sort()));
    expect(progresses.toSet().length, greaterThan(2));
    await bloc.close();
  });

  test('센터에 없는 시퀀스를 재생하면 failed가 되고, 다시 시도할 수 있다', () async {
    final sequences = [_principal];
    robot = FakeRobotController(
      sequences: sequences,
      stepDelay: const Duration(milliseconds: 10),
    );
    final bloc = GuideBloc(
      robot: robot,
      places: _FixedPlaces(),
      placeKey: 'seq-missing',
    )..add(const GuideStarted());
    await bloc.stream.firstWhere((s) => s.phase == GuidePhase.failed);

    bloc.add(const GuideRetryRequested());
    await bloc.stream.firstWhere((s) => s.phase == GuidePhase.moving);
    await bloc.stream.firstWhere((s) => s.phase == GuidePhase.failed);
    await bloc.close();
  });

  test('안내 중지를 누르면 재생을 멈추고 stopped가 된다', () async {
    final bloc = build('seq-principal')..add(const GuideStarted());
    await bloc.stream.firstWhere((s) => s.phase == GuidePhase.moving);

    bloc.add(const GuideStopRequested());
    await bloc.stream.firstWhere((s) => s.phase == GuidePhase.stopped);
    // 멈춘 뒤에는 도착 이벤트가 오지 않는다.
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(bloc.state.phase, GuidePhase.stopped);
    await bloc.close();
  });

  test('없는 장소 키면 notFound가 된다', () async {
    final bloc = build('nowhere')..add(const GuideStarted());
    await bloc.stream.firstWhere((s) => s.phase == GuidePhase.notFound);
    await bloc.close();
  });

  test('안내 완료를 누르면 재생을 멈추고 바로 arrived가 된다', () async {
    robot = fake(stepDelay: const Duration(seconds: 5));
    final bloc = build('seq-principal')..add(const GuideStarted());
    await bloc.stream.firstWhere((s) => s.phase == GuidePhase.moving);

    bloc.add(const GuideCompleteRequested());
    final arrived = await bloc.stream.firstWhere(
      (s) => s.phase == GuidePhase.arrived,
    );
    expect(arrived.progress, 1);
    await bloc.close();
  });
}

/// 로봇에는 없는 시퀀스 id를 가진 장소 하나만 돌려주는 저장소.
class _FixedPlaces implements PlaceRepository {
  @override
  Future<List<Place>> getPlaces() async => [
    await getPlace('seq-missing') ?? _p,
  ];

  @override
  Future<Place?> getPlace(String key) async => key == _p.key ? _p : null;

  static const _p = Place(key: 'seq-missing', name: '없는 곳');
}
