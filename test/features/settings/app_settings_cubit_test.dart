import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_map.dart';
import 'package:g_mate/features/place/data/robot_floor_repository.dart';
import 'package:g_mate/features/place/data/sequence_place_repository.dart';
import 'package:g_mate/features/settings/data/in_memory_app_settings_repository.dart';
import 'package:g_mate/features/settings/domain/app_settings.dart';
import 'package:g_mate/features/settings/domain/region_summary.dart';
import 'package:g_mate/features/settings/presentation/bloc/app_settings_cubit.dart';
import 'package:g_mate/features/speech/data/in_memory_speech_settings_repository.dart';
import 'package:g_mate/features/speech/domain/speech_settings.dart';
import 'package:g_mate/features/tour/data/sequence_tour_repository.dart';

void main() {
  late FakeRobotController robot;
  late InMemoryAppSettingsRepository repo;
  late InMemorySpeechSettingsRepository speech;
  late AppSettingsCubit cubit;

  setUp(() {
    robot = FakeRobotController(
      maps: const [RobotMap(id: 'm1', name: '1floor')],
    );
    repo = InMemoryAppSettingsRepository();
    speech = InMemorySpeechSettingsRepository();
    cubit = AppSettingsCubit(
      robot: robot,
      settings: repo,
      speech: speech,
      floors: RobotFloorRepository(robot),
    );
  });

  tearDown(() async {
    await cubit.close();
    robot.dispose();
  });

  test('저장된 설정이 없으면 전체 지역, 보통 속도, 어두운 테마다', () async {
    await cubit.load();
    expect(cubit.state, const AppSettings());
    expect(cubit.state.regionLabel, '전체');
  });

  test('앱이 켜지면 저장된 이동 속도와 음성 설정을 temi에 넘긴다', () async {
    await repo.save(const AppSettings(speed: 10));
    await speech.save(
      const SpeechSettings(gender: VoiceGender.male, volume: 9),
    );
    await cubit.load();

    expect(robot.goToSpeed, 10);
    expect(robot.ttsVoice?.male, isTrue);
    expect(robot.ttsVoice?.volume, 9);
  });

  test('테마, 속도, 지역을 바꾸면 저장한다', () async {
    await cubit.load();
    await cubit.selectTheme(ThemeChoice.light);
    await cubit.selectSpeed(4);
    await cubit.selectRegion('1층 내부');

    final saved = await repo.load();
    expect(saved.theme, ThemeChoice.light);
    expect(saved.speed, 4);
    expect(saved.region, '1층 내부');
    expect(robot.goToSpeed, 4);
  });

  test('이동 속도는 0.1~1.5 m/s 안으로 맞춰 저장하고 temi에 넘긴다', () async {
    await cubit.load();
    expect(cubit.state.speed, 7);
    await cubit.selectSpeed(8);
    expect(robot.goToSpeed, 8);
    expect((await repo.load()).speed, 8);
    await cubit.selectSpeed(0);
    expect(cubit.state.speed, 1);
    expect(robot.goToSpeed, 1);
    await cubit.selectSpeed(99);
    expect(cubit.state.speed, 15);
    expect(robot.goToSpeed, 15);
  });

  test('지역을 고르면 그 층의 지도를 한 번만 불러온다', () async {
    await cubit.load();
    await cubit.selectRegion('1층 내부');
    await cubit.selectRegion('1층 외부');
    expect(robot.loadedMaps, ['m1']);

    await cubit.selectRegion(null);
    expect(cubit.state.region, isNull);
  });

  test('지역 목록은 장소·투어 태그에서 모아 층 순서로 센다', () async {
    final regions = RegionSummary.collect(
      await SequencePlaceRepository(robot).getPlaces(),
      await SequenceTourRepository(robot).getTours(),
    );

    expect([for (final r in regions) r.name], ['1층', '1층 내부', '1층 외부']);
    final indoor = regions[1];
    expect(indoor.placeCount, 3);
    expect(indoor.summary, '장소 3곳');
    expect(regions.first.tourCount, 1);
    expect(regions.first.summary, '장소 0곳, 투어 1개');
  });
}
