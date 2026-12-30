import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/robot_speed.dart';
import 'package:g_mate/features/place/domain/place.dart';
import 'package:g_mate/features/rules/domain/app_defaults.dart';
import 'package:g_mate/features/rules/domain/app_rules.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';
import 'package:g_mate/features/rules/domain/rules_parser.dart';
import 'package:g_mate/features/settings/domain/app_settings.dart';
import 'package:g_mate/features/speech/domain/speech_settings.dart';
import 'package:g_mate/features/speech/presentation/voice_scripts.dart';

import '../../flutter_test_config.dart';

RulesFiles _files({String? voice, String? tags, String? defaults}) {
  final base = readAssetRuleFiles();
  return RulesFiles(
    voiceCommands: voice ?? base.voiceCommands,
    tagRules: tags ?? base.tagRules,
    appDefaults: defaults ?? base.appDefaults,
  );
}

void main() {
  group('앱에 넣은 기본 사본(assets/rules)', () {
    final rules = loadAssetRules();

    test('태그 규칙이 앱 코드가 아는 값과 같다', () {
      final tags = rules.tags;
      expect(tags.placeKind, '이동');
      expect(tags.tourKind, '투어');
      expect(tags.tourPlacePrefix, '장소:');
      expect(tags.indoor.tag, '실내');
      expect(tags.outdoor.tag, '실외');
      expect(tags.outdoor.regionSuffix, '외부');
      expect(tags.regionAll, '전체');
      expect(tags.floorLabelOf('1층'), '1층');
      expect(tags.floorLabelOf('2F'), '2층');
      expect(tags.floorLabelOf('1floor'), '1층');
      expect(tags.floorLabelOf('지하 2층'), '지하2층');
      expect(tags.floorLabelOf('B1'), '지하1층');
      expect(tags.floorLabelOf('본관'), isNull);
      expect(tags.tourPlaceNumber.firstMatch('2.급식실')?.group(2), '급식실');
    });

    test('설정 기본값이 앱의 내장 기본값과 같다', () {
      final d = rules.defaults;
      expect(AppSettings.initial(), const AppSettings());
      expect(d.region, isNull);
      expect(d.robotSpeed, RobotSpeed.medium);
      expect(SpeechSettings.initial(), const SpeechSettings());
      expect(
        Duration(seconds: d.commandWaitSeconds.defaultValue),
        SpeechSettings.defaultCommandWait,
      );
      expect(SpeechSettings.minSpeed, 0.5);
      expect(SpeechSettings.maxSpeed, 2.0);
      expect(SpeechSettings.minPitch, -10);
      expect(SpeechSettings.maxPitch, 10);
      expect(SpeechSettings.minVolume, 0);
      expect(SpeechSettings.maxVolume, 10);
      expect(SpeechSettings.minCommandWait, const Duration(seconds: 1));
      expect(SpeechSettings.maxCommandWait, const Duration(seconds: 10));
      expect(d.idleHome, const Duration(seconds: 10));
      expect(d.adminHold, const Duration(seconds: 3));
    });

    test('모든 화면의 명령 id는 코드가 아는 것이고, 코드가 아는 id는 모두 있다', () {
      for (final entry in VoiceScripts.knownCommands.entries) {
        final screen = rules.voice.screens[entry.key];
        expect(screen, isNotNull, reason: '화면 ${entry.key}');
        final ids = {for (final c in screen!.commands) c.id};
        expect(ids, entry.value, reason: '화면 ${entry.key}');
      }
      expect(
        rules.voice.screens.keys.toSet(),
        VoiceScripts.knownCommands.keys.toSet(),
      );
    });

    test('장소·코스 이름 명령은 코드가 아는 id 접두어와 목록을 쓴다', () {
      final place = rules.voice.screens[VoiceScripts.placeSelectScreen]!;
      expect(place.dynamicCommands.single.idPrefix, VoiceScripts.placePrefix);
      expect(place.dynamicCommands.single.source, 'places');
      final tour = rules.voice.screens[VoiceScripts.tourSelectScreen]!;
      expect(tour.dynamicCommands.single.idPrefix, VoiceScripts.tourPrefix);
      expect(tour.dynamicCommands.single.source, 'tours');
    });
  });

  group('깨진 규칙', () {
    test('YAML 문법이 틀리면 RulesFormatException', () {
      expect(
        () => RulesParser.parse(_files(voice: 'version: 1\nscreens: [')),
        throwsA(isA<RulesFormatException>()),
      );
    });

    test('version이 없으면 거절한다', () {
      expect(
        () => RulesParser.parse(_files(tags: 'sequences: {}')),
        throwsA(isA<RulesFormatException>()),
      );
    });

    test('화면이 빠지면 거절한다', () {
      expect(
        () => RulesParser.parse(
          _files(voice: 'version: 1\nscreens:\n  home: {}\n'),
        ),
        throwsA(isA<RulesFormatException>()),
      );
    });

    test('정규식이 틀리면 거절한다', () {
      final broken = readAssetRuleFiles().tagRules.replaceFirst(
        r"'^(\d+)\s*(층|f|floor)$'",
        "'^(\\d+'",
      );
      expect(
        () => RulesParser.parse(_files(tags: broken)),
        throwsA(isA<RulesFormatException>()),
      );
    });

    group('예전 규칙 파일의 zone 키', () {
      final base = readAssetRuleFiles().tagRules;

      test('zoneName과 priority가 있어도 오류 없이 무시한다', () {
        final old = base
            .replaceFirst(
              'indoor:\n      regionSuffix: 내부',
              'indoor:\n      zoneName: 내부\n      regionSuffix: 내부',
            )
            .replaceFirst(
              'outdoor:\n      regionSuffix: 외부',
              'outdoor:\n      zoneName: 외부\n      regionSuffix: 외부',
            )
            .replaceFirst(
              '  # 보이는 범위',
              '  priority:\n    place: [zone, tags]\n    tour: [tags, zone]\n\n  # 보이는 범위',
            );
        expect(old, contains('zoneName:'));
        expect(old, contains('priority:'));
        final rules = RulesParser.parse(_files(tags: old));
        expect(rules.tags.indoor.regionSuffix, '내부');
        expect(rules.tags.outdoor.regionSuffix, '외부');
      });

      test('zone 키가 없어도 통과한다', () {
        expect(base, isNot(contains('zoneName:')));
        expect(() => RulesParser.parse(_files(tags: base)), returnsNormally);
      });

      test('내부와 외부의 지역 이름이 같으면 거절한다', () {
        final broken = base.replaceFirst(
          'regionSuffix: 외부',
          'regionSuffix: 내부',
        );
        expect(
          () => RulesParser.parse(_files(tags: broken)),
          throwsA(isA<RulesFormatException>()),
        );
      });
    });

    test('기본값이 범위를 벗어나면 거절한다', () {
      final broken = readAssetRuleFiles().appDefaults.replaceFirst(
        'volume: { default: 6, min: 0, max: 10 }',
        'volume: { default: 60, min: 0, max: 10 }',
      );
      expect(
        () => RulesParser.parse(_files(defaults: broken)),
        throwsA(isA<RulesFormatException>()),
      );
    });

    group('음성 듣기 기준', () {
      String withVoiceKeys(String keys) =>
          readAssetRuleFiles().appDefaults.replaceFirst(
            RegExp(r'    hintRepeats: .*\n(    .*\n)*?(?=  timers:)'),
            keys,
          );

      test('기본 사본의 값은 코드 기본값과 같다', () {
        expect(loadAssetRules().defaults.listening, const VoiceListening());
      });

      test('키가 없는 파일도 코드 기본값으로 읽는다', () {
        final rules = RulesParser.parse(_files(defaults: withVoiceKeys('')));
        expect(rules.defaults.listening, const VoiceListening());
        expect(rules.defaults.listening.hintRepeats, 2);
        expect(
          rules.defaults.listening.commandDelay,
          const Duration(milliseconds: 1200),
        );
        expect(
          rules.defaults.listening.speakTimeout,
          const Duration(seconds: 30),
        );
        expect(rules.defaults.listening.minPhraseLength, 3);
        expect(rules.defaults.listening.acceptUnpromptedSpeech, isTrue);
      });

      test('값을 바꾸면 그대로 반영한다', () {
        final rules = RulesParser.parse(
          _files(
            defaults: withVoiceKeys(
              '    hintRepeats: { default: 0, min: 0, max: 5 }\n'
              '    commandDelayMs: { default: 500, min: 0, max: 5000 }\n'
              '    speakTimeoutSeconds: { default: 10, min: 5, max: 120 }\n'
              '    minPhraseLength: { default: 2, min: 1, max: 10 }\n'
              '    acceptUnpromptedSpeech: false\n',
            ),
          ),
        );
        final l = rules.defaults.listening;
        expect(l.hintRepeats, 0);
        expect(l.commandDelay, const Duration(milliseconds: 500));
        expect(l.speakTimeout, const Duration(seconds: 10));
        expect(l.minPhraseLength, 2);
        expect(l.acceptUnpromptedSpeech, isFalse);
      });

      test('범위 밖이거나 형식이 틀린 값은 거절한다', () {
        for (final bad in [
          'hintRepeats: { default: 6, min: 0, max: 5 }',
          'hintRepeats: { default: 2, min: 3, max: 1 }',
          'hintRepeats: 2',
          'commandDelayMs: { default: 5001, min: 0, max: 5000 }',
          'speakTimeoutSeconds: { default: 4, min: 5, max: 120 }',
          'minPhraseLength: { default: 11, min: 1, max: 10 }',
          'minPhraseLength: { default: abc, min: 1, max: 10 }',
          'acceptUnpromptedSpeech: 1',
        ]) {
          expect(
            () => RulesParser.parse(
              _files(defaults: withVoiceKeys('    $bad\n')),
            ),
            throwsA(isA<RulesFormatException>()),
            reason: bad,
          );
        }
      });

      test('경계값은 받아들인다', () {
        for (final ok in [
          'hintRepeats: { default: 5, min: 0, max: 5 }',
          'commandDelayMs: { default: 0, min: 0, max: 5000 }',
          'commandDelayMs: { default: 5000, min: 0, max: 5000 }',
          'speakTimeoutSeconds: { default: 5, min: 5, max: 120 }',
          'minPhraseLength: { default: 1, min: 1, max: 10 }',
          'minPhraseLength: { default: 10, min: 1, max: 10 }',
        ]) {
          expect(
            () =>
                RulesParser.parse(_files(defaults: withVoiceKeys('    $ok\n'))),
            returnsNormally,
            reason: ok,
          );
        }
      });
    });

    test('이동 속도 기본값은 0.1 m/s 정수로 바뀌어 설정의 처음 값이 된다', () {
      for (final (name, tenths) in [('slow', 4), ('medium', 7), ('high', 10)]) {
        final defaults = readAssetRuleFiles().appDefaults.replaceFirst(
          'default: medium',
          'default: $name',
        );
        final rules = RulesParser.parse(_files(defaults: defaults));
        final saved = AppRules.current;
        AppRules.use(rules);
        addTearDown(() => AppRules.use(saved));
        expect(AppSettings.initial().speed, tenths);
      }
    });

    test('알 수 없는 이동 속도는 거절한다', () {
      final broken = readAssetRuleFiles().appDefaults.replaceFirst(
        'default: medium',
        'default: turbo',
      );
      expect(
        () => RulesParser.parse(_files(defaults: broken)),
        throwsA(isA<RulesFormatException>()),
      );
    });

    test('최상위가 맵이 아니면 거절한다', () {
      expect(
        () => RulesParser.parse(_files(defaults: '- a\n- b')),
        throwsA(isA<RulesFormatException>()),
      );
    });
  });

  group('파일끼리 맞는지 검사', () {
    test('처음 지역이 태그 규칙의 지역 이름과 맞지 않으면 거절한다', () {
      final defaults = readAssetRuleFiles().appDefaults.replaceFirst(
        'region: all',
        'region: 아무 말',
      );
      expect(
        () => RulesParser.parse(_files(defaults: defaults)),
        throwsA(isA<RulesFormatException>()),
      );
    });

    test('처음 지역이 층이나 내부·외부 이름이면 받아들인다', () {
      for (final region in ['1층', '1층 내부', '2층 운동장', '외부']) {
        final defaults = readAssetRuleFiles().appDefaults.replaceFirst(
          'region: all',
          'region: $region',
        );
        expect(
          RulesParser.parse(_files(defaults: defaults)).defaults.region,
          region,
        );
      }
    });

    test('장소 이동과 투어의 종류 태그가 같으면 거절한다', () {
      final tags = readAssetRuleFiles().tagRules.replaceFirst(
        'tour: 투어',
        'tour: 이동',
      );
      expect(
        () => RulesParser.parse(_files(tags: tags)),
        throwsA(isA<RulesFormatException>()),
      );
    });

    test('내부와 외부가 같으면 거절한다', () {
      final tags = readAssetRuleFiles().tagRules.replaceFirst(
        'outdoor: 실외',
        'outdoor: 실내',
      );
      expect(
        () => RulesParser.parse(_files(tags: tags)),
        throwsA(isA<RulesFormatException>()),
      );
    });
  });

  group('YAML을 바꾸면 앱 동작이 따라간다', () {
    final original = AppRules.current;
    tearDown(() => AppRules.use(original));

    test('문구와 알아들을 말을 바꾼다', () {
      final changed = readAssetRuleFiles().voiceCommands.replaceFirst(
        '- 안내 시작\n',
        '- 가자\n',
      );
      expect(changed, contains('- 가자'));
      AppRules.use(RulesParser.parse(_files(voice: changed)));
      final script = VoiceScripts.placeConfirm(const _FakePlace().place);
      expect(script.match('가자')?.id, VoiceScripts.startCommand);
      expect(script.commands.first.phrases, ['가자', '시작', '출발']);
    });

    test('코드가 모르는 명령 id는 무시한다', () {
      final changed = readAssetRuleFiles().voiceCommands.replaceFirst(
        '  placeConfirm:\n',
        '  placeConfirm:\n    extra: 0\n',
      );
      // 모르는 키는 무시하고, 모르는 id의 명령도 무시한다.
      final withUnknown = changed.replaceFirst(
        '    commands:\n    - id: start\n      phrases:\n      - 안내 시작',
        '    commands:\n    - id: dance\n      phrases:\n      - 춤춰\n    - id: start\n      phrases:\n      - 안내 시작',
      );
      expect(withUnknown, contains('dance'));
      AppRules.use(RulesParser.parse(_files(voice: withUnknown)));
      final script = VoiceScripts.placeConfirm(const _FakePlace().place);
      expect(script.match('춤춰'), isNull);
      expect(script.match('안내 시작')?.id, VoiceScripts.startCommand);
    });

    test('층 태그 모양과 종류 태그를 바꾼다', () {
      final changed = readAssetRuleFiles().tagRules.replaceFirst(
        'place: 이동',
        'place: 길안내',
      );
      AppRules.use(RulesParser.parse(_files(tags: changed)));
      expect(AppRules.current.tags.placeKind, '길안내');
    });
  });
}

class _FakePlace {
  const _FakePlace();
  Place get place => const Place(key: 'k', name: '과학실');
}
