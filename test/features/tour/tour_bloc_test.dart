import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/tour/data/sequence_tour_repository.dart';
import 'package:g_mate/features/tour/domain/tour.dart';
import 'package:g_mate/features/tour/domain/tour_repository.dart';
import 'package:g_mate/features/tour/presentation/bloc/tour_bloc.dart';

const _tour = RobotSequence(
  id: 'seq-first',
  name: '첫 방문 코스',
  description: '대표 장소를 둘러봐요',
  tags: [tourSequenceTag],
  stepCount: 3,
);

void main() {
  late FakeRobotController robot;

  FakeRobotController fake({
    Duration stepDelay = const Duration(milliseconds: 10),
  }) => FakeRobotController(sequences: const [_tour], stepDelay: stepDelay);

  setUp(() => robot = fake());
  tearDown(() => robot.dispose());

  TourBloc build(String key) => TourBloc(
    robot: robot,
    tours: SequenceTourRepository(robot),
    tourKey: key,
  );

  test('시퀀스를 재생하며 단계를 알리고 끝나면 finished가 된다', () async {
    final bloc = build('seq-first')..add(const TourStarted());
    final steps = <int>[];
    final sub = bloc.stream.listen((s) => steps.add(s.step));

    final playing = await bloc.stream.firstWhere(
      (s) => s.phase == TourPhase.playing,
    );
    expect(playing.tour?.name, '첫 방문 코스');
    expect(playing.totalSteps, 3);

    final finished = await bloc.stream.firstWhere(
      (s) => s.phase == TourPhase.finished,
    );
    await sub.cancel();

    expect(finished.progress, 1);
    expect(steps, containsAllInOrder([1, 2, 3]));
    await bloc.close();
  });

  test('없는 코스면 notFound가 된다', () async {
    final bloc = build('nowhere')..add(const TourStarted());
    await bloc.stream.firstWhere((s) => s.phase == TourPhase.notFound);
    await bloc.close();
  });

  test('투어 중지를 누르면 재생을 멈추고 stopped가 된다', () async {
    robot = fake(stepDelay: const Duration(seconds: 5));
    final bloc = build('seq-first')..add(const TourStarted());
    await bloc.stream.firstWhere((s) => s.phase == TourPhase.playing);

    bloc.add(const TourStopRequested());
    await bloc.stream.firstWhere((s) => s.phase == TourPhase.stopped);
    await bloc.close();
  });

  test('투어 마치기를 누르면 재생을 멈추고 바로 finished가 된다', () async {
    robot = fake(stepDelay: const Duration(seconds: 5));
    final bloc = build('seq-first')..add(const TourStarted());
    await bloc.stream.firstWhere((s) => s.phase == TourPhase.playing);

    bloc.add(const TourFinishRequested());
    final finished = await bloc.stream.firstWhere(
      (s) => s.phase == TourPhase.finished,
    );
    expect(finished.progress, 1);
    await bloc.close();
  });

  test('재생 오류면 failed가 되고, 다시 시도하면 처음부터 재생한다', () async {
    // 센터에서 시퀀스가 사라져 재생할 수 없는 상황.
    robot = fake();
    final bloc = TourBloc(robot: robot, tours: _OneTour(), tourKey: 'seq-gone')
      ..add(const TourStarted());
    await bloc.stream.firstWhere((s) => s.phase == TourPhase.failed);

    bloc.add(const TourRetryRequested());
    await bloc.stream.firstWhere((s) => s.phase == TourPhase.playing);
    await bloc.stream.firstWhere((s) => s.phase == TourPhase.failed);
    await bloc.close();
  });
}

/// 로봇에는 없는 시퀀스 id의 코스 하나만 돌려주는 저장소.
class _OneTour implements TourRepository {
  static const _t = Tour(key: 'seq-gone', name: '사라진 코스');

  @override
  Future<List<Tour>> getTours() async => [_t];

  @override
  Future<Tour?> getTour(String key) async => key == _t.key ? _t : null;
}
