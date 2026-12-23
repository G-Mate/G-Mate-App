import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_event.dart';
import 'package:g_mate/features/rules/domain/app_defaults.dart';
import 'package:g_mate/features/rules/domain/app_rules.dart';
import 'package:g_mate/features/speech/data/in_memory_speech_settings_repository.dart';
import 'package:g_mate/features/speech/domain/speech_settings.dart';
import 'package:g_mate/features/speech/domain/voice_script.dart';
import 'package:g_mate/features/speech/presentation/bloc/voice_guide_cubit.dart';
import 'package:g_mate/features/speech/presentation/bloc/voice_guide_state.dart';

void main() {
  const step = Duration(milliseconds: 100);
  const listen = Duration(seconds: 2);
  const wait = Duration(seconds: 3);
  const script = VoiceScript(
    intro: [
      VoiceLine('어디로 갈까요?'),
      VoiceLine('카드', cue: 'flash'),
    ],
    hint: '장소 목록이라고 말씀해 주세요.',
    commands: [
      VoiceCommand('list', ['장소 목록']),
    ],
  );

  late FakeRobotController robot;
  late List<String> spoken;
  late List<String> asked;
  late VoiceGuideCubit cubit;

  void setUpAll(FakeAsync async) {
    robot = FakeRobotController(stepDelay: step, listenDuration: listen);
    spoken = [];
    asked = [];
    robot.events.listen((e) {
      if (e is TtsStatusChanged && e.status == TtsStatus.started) {
        spoken.add(e.text);
      }
    });
    cubit = VoiceGuideCubit(
      robot: _AskRecorder(robot, asked),
      settings: InMemorySpeechSettingsRepository()
        ..save(const SpeechSettings(commandWait: wait)),
    );
  }

  test('글을 차례로 읽고, 기다린 뒤 할 수 있는 말을 안내하고 듣는다', () {
    fakeAsync((async) {
      setUpAll(async);
      cubit.start(script);
      async.elapse(step * 3);
      expect(spoken, ['어디로 갈까요?', '카드']);
      expect(cubit.state.cue, 'flash');
      expect(cubit.state.cueCount, 1);
      expect(cubit.state.phase, VoicePhase.waiting);

      async.elapse(wait);
      expect(asked, ['장소 목록이라고 말씀해 주세요.']);
      expect(cubit.state.phase, VoicePhase.listening);

      async.elapse(step);
      robot.hearSpeech('장소 목록 알려 줘');
      async.flushMicrotasks();
      // 알아들은 말을 잠깐 보여 준 뒤 명령을 수행한다.
      expect(cubit.state.phase, VoicePhase.recognized);
      expect(cubit.state.recognized, '장소 목록');
      expect(cubit.state.command, isNull);

      async.elapse(VoiceGuideCubit.defaultCommandDelay);
      expect(cubit.state.command, 'list');
      expect(cubit.state.commandCount, 1);
      expect(cubit.state.phase, VoicePhase.idle);
      cubit.close();
      robot.dispose();
    });
  });

  group('듣기 기준(규칙 파일 값)', () {
    late AppRules saved;
    setUp(() => saved = AppRules.current);
    tearDown(() => AppRules.use(saved));

    void useListening(VoiceListening listening) {
      final base = AppRules.current;
      AppRules.use(
        AppRules(
          voice: base.voice,
          tags: base.tags,
          defaults: AppDefaults(
            region: base.defaults.region,
            robotSpeed: base.defaults.robotSpeed,
            theme: base.defaults.theme,
            voiceGender: base.defaults.voiceGender,
            voiceSpeed: base.defaults.voiceSpeed,
            voicePitch: base.defaults.voicePitch,
            voiceVolume: base.defaults.voiceVolume,
            commandWaitSeconds: base.defaults.commandWaitSeconds,
            idleHome: base.defaults.idleHome,
            adminHold: base.defaults.adminHold,
            listening: listening,
          ),
        ),
      );
    }

    test('commandDelayMs만큼 보여 준 뒤 수행한다', () {
      useListening(const VoiceListening(commandDelay: Duration(seconds: 2)));
      fakeAsync((async) {
        setUpAll(async);
        cubit.start(script);
        async.elapse(step * 3 + wait + step);
        robot.hearSpeech('장소 목록');
        async.flushMicrotasks();
        async.elapse(const Duration(milliseconds: 1900));
        expect(cubit.state.command, isNull);
        async.elapse(const Duration(milliseconds: 200));
        expect(cubit.state.command, 'list');
        cubit.close();
        robot.dispose();
      });
    });

    test('짧은 문구는 문장 속에 있으면 무시하고 그 말만 하면 맞는다', () {
      useListening(const VoiceListening(minPhraseLength: 3));
      const shortScript = VoiceScript(
        hint: '취소라고 말씀해 주세요.',
        commands: [
          VoiceCommand('cancel', ['취소']),
        ],
      );
      fakeAsync((async) {
        setUpAll(async);
        cubit.start(shortScript);
        async.elapse(wait + step);
        robot.hearSpeech('음 취소할게요');
        async.flushMicrotasks();
        expect(cubit.state.phase, isNot(VoicePhase.recognized));
        robot.hearSpeech('취소');
        async.flushMicrotasks();
        expect(cubit.state.phase, VoicePhase.recognized);
        async.elapse(VoiceGuideCubit.defaultCommandDelay);
        expect(cubit.state.command, 'cancel');
        cubit.close();
        robot.dispose();
      });
    });

    test('acceptUnpromptedSpeech가 false면 묻는 중이 아닐 때 온 말은 무시한다', () {
      useListening(const VoiceListening(acceptUnpromptedSpeech: false));
      fakeAsync((async) {
        setUpAll(async);
        cubit.start(script);
        async.elapse(step * 3);
        expect(cubit.state.phase, VoicePhase.waiting);
        robot.hearSpeech('장소 목록');
        async.flushMicrotasks();
        async.elapse(VoiceGuideCubit.defaultCommandDelay * 2);
        expect(cubit.state.phase, VoicePhase.waiting);
        expect(cubit.state.command, isNull);

        // 앱이 묻는 중에 온 말은 받는다.
        async.elapse(const Duration(milliseconds: 700));
        expect(cubit.state.phase, VoicePhase.listening);
        robot.hearSpeech('장소 목록');
        async.flushMicrotasks();
        async.elapse(VoiceGuideCubit.defaultCommandDelay);
        expect(cubit.state.command, 'list');
        cubit.close();
        robot.dispose();
      });
    });

    test('acceptUnpromptedSpeech가 true(기본)면 묻는 중이 아닐 때도 받는다', () {
      fakeAsync((async) {
        setUpAll(async);
        cubit.start(script);
        async.elapse(step * 3);
        robot.hearSpeech('장소 목록');
        async.flushMicrotasks();
        async.elapse(VoiceGuideCubit.defaultCommandDelay);
        expect(cubit.state.command, 'list');
        cubit.close();
        robot.dispose();
      });
    });
  });

  test('대답이 없으면 한 번 더 안내하고, 그래도 없으면 그만둔다', () {
    fakeAsync((async) {
      setUpAll(async);
      cubit.start(script);
      async.elapse(step * 3 + wait + step + listen);
      expect(asked, hasLength(1));
      async.elapse(wait + step + listen);
      expect(asked, hasLength(2));
      async.elapse(wait * 3);
      expect(asked, hasLength(2));
      expect(cubit.state.phase, VoicePhase.idle);
      cubit.close();
      robot.dispose();
    });
  });

  test('알아듣지 못한 말이면 바로 다시 안내한다', () {
    fakeAsync((async) {
      setUpAll(async);
      cubit.start(script);
      async.elapse(step * 3 + wait + step);
      robot.hearSpeech('배고파');
      async.flushMicrotasks();
      expect(asked, [
        '장소 목록이라고 말씀해 주세요.',
        '${VoiceGuideCubit.notUnderstood} 장소 목록이라고 말씀해 주세요.',
      ]);
      expect(cubit.state.command, isNull);
      cubit.close();
      robot.dispose();
    });
  });

  test('화면을 누르면 읽던 말을 멈추고 더 안내하지 않는다', () {
    fakeAsync((async) {
      setUpAll(async);
      cubit.start(script);
      async.elapse(step ~/ 2);
      cubit.interact();
      async.elapse(wait * 3);
      expect(spoken, ['어디로 갈까요?']);
      expect(asked, isEmpty);
      expect(cubit.state.phase, VoicePhase.idle);

      // 다시 읽으라고 하면 읽고, 기다린 뒤 안내한다.
      cubit.say('과학실, 컴퓨터실이 있어요.');
      async.elapse(step + wait);
      expect(spoken, contains('과학실, 컴퓨터실이 있어요.'));
      expect(asked, hasLength(1));
      cubit.close();
      robot.dispose();
    });
  });

  test('알아들은 말을 보여 주는 사이 화면을 누르면 명령을 수행하지 않는다', () {
    fakeAsync((async) {
      setUpAll(async);
      cubit.start(script);
      async.elapse(step * 3 + wait + step);
      robot.hearSpeech('장소 목록');
      async.flushMicrotasks();
      expect(cubit.state.phase, VoicePhase.recognized);

      cubit.interact();
      async.elapse(VoiceGuideCubit.defaultCommandDelay * 2);
      expect(cubit.state.phase, VoicePhase.idle);
      expect(cubit.state.command, isNull);
      cubit.close();
      robot.dispose();
    });
  });

  test('알아들은 말을 보여 주는 사이 새 대본을 읽어도 명령은 수행한다', () {
    fakeAsync((async) {
      setUpAll(async);
      cubit.start(script);
      async.elapse(step * 3 + wait + step);
      robot.hearSpeech('장소 목록');
      async.flushMicrotasks();

      cubit.start(const VoiceScript(intro: [VoiceLine('도착했어요.')]));
      async.elapse(VoiceGuideCubit.defaultCommandDelay);
      expect(cubit.state.command, 'list');
      cubit.close();
      robot.dispose();
    });
  });

  test('묻지 않았어도 temi를 불러 한 명령은 알아듣는다', () {
    fakeAsync((async) {
      setUpAll(async);
      cubit.start(
        const VoiceScript(
          commands: [
            VoiceCommand('stop', ['안내 중지']),
          ],
        ),
      );
      async.flushMicrotasks();
      robot.hearSpeech('안내 중지');
      async.elapse(VoiceGuideCubit.defaultCommandDelay);
      expect(cubit.state.command, 'stop');
      cubit.close();
      robot.dispose();
    });
  });
}

/// 물어본 말([FakeRobotController.askQuestion])을 기록하는 로봇.
class _AskRecorder extends FakeRobotController {
  _AskRecorder(this._robot, this._asked);

  final FakeRobotController _robot;
  final List<String> _asked;

  @override
  Stream<RobotEvent> get events => _robot.events;

  @override
  Future<void> speak(String text) => _robot.speak(text);

  @override
  Future<void> cancelSpeech() => _robot.cancelSpeech();

  @override
  Future<void> askQuestion(String text) {
    _asked.add(text);
    return _robot.askQuestion(text);
  }

  @override
  Future<void> finishConversation() => _robot.finishConversation();
}
