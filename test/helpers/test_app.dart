import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/app/app.dart';
import 'package:g_mate/app/di.dart';
import 'package:g_mate/app/router.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/widgets/gm_keep_all_text.dart';
import 'package:g_mate/core/robot/robot_controller.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/admin/data/in_memory_admin_pin_repository.dart';
import 'package:g_mate/features/admin/domain/admin_pin_repository.dart';
import 'package:g_mate/features/place/data/robot_floor_repository.dart';
import 'package:g_mate/features/place/data/sequence_place_repository.dart';
import 'package:g_mate/features/place/domain/floor_repository.dart';
import 'package:g_mate/features/place/domain/place_repository.dart';
import 'package:g_mate/features/rules/data/cached_rules_repository.dart';
import 'package:g_mate/features/rules/domain/rules_repository.dart';
import 'package:g_mate/features/settings/data/in_memory_app_settings_repository.dart';
import 'package:g_mate/features/settings/domain/app_settings.dart';
import 'package:g_mate/features/settings/domain/app_settings_repository.dart';
import 'package:g_mate/features/speech/data/in_memory_speech_settings_repository.dart';
import 'package:g_mate/features/speech/domain/speech_settings_repository.dart';
import 'package:g_mate/features/speech/presentation/bloc/voice_guide_cubit.dart';
import 'package:g_mate/features/tour/data/sequence_tour_repository.dart';
import 'package:g_mate/features/tour/domain/tour_repository.dart';

import '../features/rules/rules_fakes.dart';

/// 화면 테스트에 쓰는 센터 시퀀스: 장소 둘과 투어 하나.
final testSequences = [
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
  List<RobotSequence>? sequences,
  AppSettings settings = const AppSettings(),
  Duration stepDelay = const Duration(milliseconds: 100),
  FakeRulesRemote? rulesRemote,
}) async {
  await getIt.reset();
  final robot = FakeRobotController(
    sequences: sequences ?? testSequences,
    stepDelay: stepDelay,
  );
  getIt
    ..registerSingleton<RobotController>(robot)
    ..registerSingleton<PlaceRepository>(SequencePlaceRepository(robot))
    ..registerSingleton<FloorRepository>(RobotFloorRepository(robot))
    ..registerSingleton<SpeechSettingsRepository>(
      InMemorySpeechSettingsRepository(),
    )
    ..registerSingleton<AppSettingsRepository>(
      InMemoryAppSettingsRepository(settings),
    )
    ..registerSingleton<RulesRepository>(
      CachedRulesRepository(
        remote: rulesRemote ?? FakeRulesRemote(null),
        store: FakeRulesStore(),
        assets: FakeRulesAssets(),
      ),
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

/// [initialLocation]에서 시작하는 앱. 실제 앱과 같이 설정(테마)을 불러온다.
Widget testApp(String initialLocation) => GMateApp(
  router: createRouter(initialLocation: initialLocation),
  devVoice: false,
);

/// 화면에 [text]가 보이는지 찾는다. 단어 단위로 줄바꿈하는 글([GmKeepAllText])도 같은 글로 본다.
Finder findText(String text) => find.byWidgetPredicate(
  (w) =>
      (w is Text && w.data == text) || (w is GmKeepAllText && w.text == text),
  description: 'text "$text"',
);

/// [text]를 포함하는 글을 찾는다. 줄바꿈 문자는 띄어쓰기로 본다.
Finder findTextContaining(String text) {
  bool has(String? s) => s != null && s.replaceAll('\n', ' ').contains(text);
  return find.byWidgetPredicate(
    (w) => (w is Text && has(w.data)) || (w is GmKeepAllText && has(w.text)),
    description: 'text containing "$text"',
  );
}
