import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/app/di.dart';
import 'package:g_mate/app/router.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_controller.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/core/theme/app_theme.dart';
import 'package:g_mate/features/admin/data/in_memory_admin_pin_repository.dart';
import 'package:g_mate/features/admin/domain/admin_pin_repository.dart';
import 'package:g_mate/features/place/data/sequence_place_repository.dart';
import 'package:g_mate/features/place/data/robot_floor_repository.dart';
import 'package:g_mate/features/place/domain/floor_repository.dart';
import 'package:g_mate/features/place/domain/place_repository.dart';
import 'package:g_mate/features/speech/data/in_memory_speech_settings_repository.dart';
import 'package:g_mate/features/speech/domain/speech_settings_repository.dart';
import 'package:g_mate/features/speech/presentation/bloc/voice_guide_cubit.dart';
import 'package:g_mate/features/tour/data/sequence_tour_repository.dart';
import 'package:g_mate/features/tour/domain/tour_repository.dart';

/// 화면 테스트에 쓰는 센터 시퀀스: 장소 둘과 투어 하나.
const testSequences = [
  RobotSequence(
    id: 'seq-principal',
    name: '교장실',
    description: '교장 선생님이 계신 곳이에요.',
    tags: [placeSequenceTag],
    stepCount: 2,
  ),
  RobotSequence(
    id: 'seq-health',
    name: '보건실',
    description: '아플 때 쉬는 곳이에요.',
    tags: [placeSequenceTag],
    stepCount: 2,
  ),
  RobotSequence(
    id: 'seq-first-visit',
    name: '첫 방문 코스',
    description: '처음 오신 분을 위한 코스예요.',
    tags: [tourSequenceTag],
    stepCount: 4,
  ),
];

/// temi 머리 태블릿 가로 화면 (논리 크기 1280x800).
void useTabletView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1920, 1200);
  tester.view.devicePixelRatio = 1.5;
  addTearDown(tester.view.reset);
}

/// 테스트용 의존성을 새로 등록한다. 장소와 투어는 [sequences]를 가진 Fake 로봇에서 읽는다.
Future<FakeRobotController> registerTestDependencies({
  List<RobotSequence> sequences = testSequences,
  Duration stepDelay = const Duration(milliseconds: 100),
}) async {
  await getIt.reset();
  final robot = FakeRobotController(sequences: sequences, stepDelay: stepDelay);
  getIt
    ..registerSingleton<RobotController>(robot)
    ..registerSingleton<PlaceRepository>(SequencePlaceRepository(robot))
    ..registerSingleton<FloorRepository>(RobotFloorRepository(robot))
    ..registerSingleton<SpeechSettingsRepository>(
      InMemorySpeechSettingsRepository(),
    )
    ..registerSingleton<AdminPinRepository>(InMemoryAdminPinRepository())
    ..registerSingleton<TourRepository>(SequenceTourRepository(robot));
  return robot;
}

/// [text]를 들려주고, 알아들은 말을 보여 준 뒤 명령을 수행할 때까지 기다린다.
Future<void> hearCommand(
  WidgetTester tester,
  FakeRobotController robot,
  String text,
) async {
  robot.hearSpeech(text);
  await tester.pump();
  await tester.pump(VoiceGuideCubit.defaultCommandDelay);
}

/// [initialLocation]에서 시작하는 앱.
Widget testApp(String initialLocation) => MaterialApp.router(
  theme: AppTheme.light(),
  debugShowCheckedModeBanner: false,
  routerConfig: createRouter(initialLocation: initialLocation),
);
