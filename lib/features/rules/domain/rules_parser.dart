import 'package:yaml/yaml.dart';

import '../../../core/robot/robot_speed.dart';
import 'app_defaults.dart';
import 'app_rules.dart';
import 'rules_files.dart';
import 'tag_rules.dart';
import 'voice_rules.dart';

/// 규칙 YAML의 모양이 맞지 않을 때.
class RulesFormatException implements Exception {
  const RulesFormatException(this.message);

  final String message;

  @override
  String toString() => 'RulesFormatException: $message';
}

/// 규칙 YAML 세 파일을 읽어 [AppRules]로 만든다. 모양이 맞지 않으면
/// [RulesFormatException]을 던진다(받은 파일을 저장하기 전에 검사하는 용도).
abstract final class RulesParser {
  /// 앱이 아는 화면 이름. 규칙 파일에 모두 있어야 한다.
  static const requiredScreens = [
    'home',
    'placeSelect',
    'placeConfirm',
    'guiding',
    'arrival',
    'tourSelect',
    'tourConfirm',
    'tourMoving',
    'tourDone',
  ];

  static AppRules parse(RulesFiles files) {
    final rules = AppRules(
      voice: _voice(_load(files.voiceCommands, RulesFileKind.voice.fileName)),
      tags: _tags(_load(files.tagRules, RulesFileKind.tags.fileName)),
      defaults: _defaults(
        _load(files.appDefaults, RulesFileKind.defaults.fileName),
      ),
    );
    _crossCheck(rules);
    return rules;
  }

  /// 파일끼리 맞는지 본다. 한 파일만 새로 받았을 때 나머지와 어긋나는 것을 막는다.
  static void _crossCheck(AppRules rules) {
    final tags = rules.tags;
    if (tags.placeKind == tags.tourKind) {
      throw const RulesFormatException(
        'tag-rules.yaml: 장소 이동과 투어의 종류 태그가 같습니다',
      );
    }
    if (tags.indoor.tag == tags.outdoor.tag ||
        tags.indoor.zoneName == tags.outdoor.zoneName ||
        tags.indoor.regionSuffix == tags.outdoor.regionSuffix) {
      throw const RulesFormatException(
        'tag-rules.yaml: 내부와 외부의 태그·zone·지역 이름이 같습니다',
      );
    }
    final region = rules.defaults.region;
    if (region != null) {
      final first = region.trim().split(RegExp(r'\s+')).first;
      final known =
          tags.floorLabelOf(first) != null ||
          region == tags.indoor.regionSuffix ||
          region == tags.outdoor.regionSuffix;
      if (!known) {
        throw RulesFormatException(
          'app-defaults.yaml: 처음 지역 "$region"이 tag-rules.yaml의 지역 이름과 맞지 않습니다',
        );
      }
    }
  }

  // ── 공통 ──

  static Map<String, Object?> _load(String text, String name) {
    final Object? doc;
    try {
      doc = loadYaml(text);
    } on YamlException catch (e) {
      throw RulesFormatException('$name: YAML을 읽지 못했습니다 (${e.message})');
    }
    final map = _plain(doc);
    if (map is! Map<String, Object?>) {
      throw RulesFormatException('$name: 최상위가 맵이 아닙니다');
    }
    if (map['version'] is! int) {
      throw RulesFormatException('$name: version(정수)이 없습니다');
    }
    return map;
  }

  /// [YamlMap]·[YamlList]를 일반 맵·리스트로 바꾼다.
  static Object? _plain(Object? node) {
    if (node is YamlMap) {
      return {for (final e in node.entries) '${e.key}': _plain(e.value)};
    }
    if (node is YamlList) return [for (final e in node) _plain(e)];
    return node;
  }

  static Map<String, Object?> _map(Object? v, String path) {
    if (v is Map<String, Object?>) return v;
    throw RulesFormatException('$path: 맵이어야 합니다');
  }

  static List<Object?> _list(Object? v, String path) {
    if (v is List<Object?>) return v;
    throw RulesFormatException('$path: 리스트여야 합니다');
  }

  static String _str(Object? v, String path) {
    if (v is String && v.trim().isNotEmpty) return v;
    throw RulesFormatException('$path: 글이어야 합니다');
  }

  static int _int(Object? v, String path) {
    if (v is int) return v;
    throw RulesFormatException('$path: 정수여야 합니다');
  }

  static double _double(Object? v, String path) {
    if (v is num) return v.toDouble();
    throw RulesFormatException('$path: 숫자여야 합니다');
  }

  static RegExp _regex(String source, String path, {bool ignoreCase = false}) {
    try {
      return RegExp(source, caseSensitive: !ignoreCase);
    } on FormatException {
      throw RulesFormatException('$path: 정규식이 맞지 않습니다 ($source)');
    }
  }

  // ── tag-rules.yaml ──

  static TagRules _tags(Map<String, Object?> root) {
    const file = 'tag-rules.yaml';
    final sequences = _map(root['sequences'], '$file: sequences');
    final regions = _map(root['regions'], '$file: regions');

    final kind = _map(sequences['kind'], '$file: sequences.kind');
    final floor = _map(sequences['floor'], '$file: sequences.floor');
    final area = _map(sequences['area'], '$file: sequences.area');
    final tourPlace = _map(
      sequences['tourPlace'],
      '$file: sequences.tourPlace',
    );
    final areas = _map(regions['areas'], '$file: regions.areas');
    final indoorZone = _map(areas['indoor'], '$file: regions.areas.indoor');
    final outdoorZone = _map(areas['outdoor'], '$file: regions.areas.outdoor');

    final patterns = _list(
      floor['patterns'],
      '$file: sequences.floor.patterns',
    );
    if (patterns.isEmpty) {
      throw const RulesFormatException('$file: 층 패턴이 하나도 없습니다');
    }
    final numberPattern = _str(
      tourPlace['numberPattern'],
      '$file: sequences.tourPlace.numberPattern',
    );
    _regex(numberPattern, '$file: sequences.tourPlace.numberPattern');

    return TagRules(
      placeKind: _str(kind['place'], '$file: sequences.kind.place'),
      tourKind: _str(kind['tour'], '$file: sequences.kind.tour'),
      floorPatterns: [
        for (var i = 0; i < patterns.length; i++)
          _floorPattern(
            _map(patterns[i], '$file: sequences.floor.patterns[$i]'),
            '$file: sequences.floor.patterns[$i]',
          ),
      ],
      indoor: AreaRule(
        tag: _str(area['indoor'], '$file: sequences.area.indoor'),
        zoneName: _str(
          indoorZone['zoneName'],
          '$file: regions.areas.indoor.zoneName',
        ),
        regionSuffix: _str(
          indoorZone['regionSuffix'],
          '$file: regions.areas.indoor.regionSuffix',
        ),
      ),
      outdoor: AreaRule(
        tag: _str(area['outdoor'], '$file: sequences.area.outdoor'),
        zoneName: _str(
          outdoorZone['zoneName'],
          '$file: regions.areas.outdoor.zoneName',
        ),
        regionSuffix: _str(
          outdoorZone['regionSuffix'],
          '$file: regions.areas.outdoor.regionSuffix',
        ),
      ),
      tourPlacePrefix: _str(
        tourPlace['prefix'],
        '$file: sequences.tourPlace.prefix',
      ),
      tourPlaceNumberPattern: numberPattern,
      regionAll: _str(regions['all'], '$file: regions.all'),
    );
  }

  static FloorPattern _floorPattern(Map<String, Object?> m, String path) {
    final pattern = _str(m['pattern'], '$path.pattern');
    final ignoreCase = m['ignoreCase'] == true;
    _regex(pattern, '$path.pattern', ignoreCase: ignoreCase);
    return FloorPattern(
      pattern: pattern,
      label: _str(m['label'], '$path.label'),
      ignoreCase: ignoreCase,
    );
  }

  // ── app-defaults.yaml ──

  static AppDefaults _defaults(Map<String, Object?> root) {
    const file = 'app-defaults.yaml';
    final d = _map(root['defaults'], '$file: defaults');
    final robot = _map(d['robot'], '$file: defaults.robot');
    final speed = _map(robot['speed'], '$file: defaults.robot.speed');
    final screen = _map(d['screen'], '$file: defaults.screen');
    final theme = _map(screen['theme'], '$file: defaults.screen.theme');
    final voice = _map(d['voice'], '$file: defaults.voice');
    final gender = _map(voice['gender'], '$file: defaults.voice.gender');
    final timers = _map(d['timers'], '$file: defaults.timers');

    final speedName = _str(
      speed['default'],
      '$file: defaults.robot.speed.default',
    );
    final robotSpeed = RobotSpeed.values
        .where((s) => s.name == speedName)
        .firstOrNull;
    if (robotSpeed == null) {
      throw RulesFormatException('$file: 이동 속도 "$speedName"을 모릅니다');
    }
    final themeName = _str(
      theme['default'],
      '$file: defaults.screen.theme.default',
    );
    if (themeName != 'dark' && themeName != 'light') {
      throw RulesFormatException('$file: 화면 테마 "$themeName"을 모릅니다');
    }
    final genderName = _str(
      gender['default'],
      '$file: defaults.voice.gender.default',
    );
    if (genderName != 'female' && genderName != 'male') {
      throw RulesFormatException('$file: 목소리 "$genderName"을 모릅니다');
    }

    final region = _str(d['region'], '$file: defaults.region');
    final idle = _int(
      timers['idleHomeSeconds'],
      '$file: defaults.timers.idleHomeSeconds',
    );
    final hold = _int(
      timers['adminHoldSeconds'],
      '$file: defaults.timers.adminHoldSeconds',
    );
    if (idle <= 0 || hold <= 0) {
      throw const RulesFormatException('$file: 타이머는 1초 이상이어야 합니다');
    }

    return AppDefaults(
      region: region == 'all' ? null : region,
      robotSpeed: robotSpeed,
      theme: themeName,
      voiceGender: genderName,
      voiceSpeed: _doubleRange(voice['speed'], '$file: defaults.voice.speed'),
      voicePitch: _intRange(voice['pitch'], '$file: defaults.voice.pitch'),
      voiceVolume: _intRange(voice['volume'], '$file: defaults.voice.volume'),
      commandWaitSeconds: _intRange(
        voice['commandWaitSeconds'],
        '$file: defaults.voice.commandWaitSeconds',
        minAllowed: 1,
      ),
      idleHome: Duration(seconds: idle),
      adminHold: Duration(seconds: hold),
      listening: _listening(voice, file),
    );
  }

  /// `defaults.voice`의 듣기 기준. 키가 없으면 코드 기본값을 쓰고,
  /// 있으면 `{ default, min, max }` 범위를 검사해 default를 쓴다.
  static VoiceListening _listening(Map<String, Object?> voice, String file) {
    const base = VoiceListening();
    int value(String key, int fallback) {
      if (voice[key] == null) return fallback;
      return _intRange(voice[key], '$file: defaults.voice.$key').defaultValue;
    }

    final unprompted = voice['acceptUnpromptedSpeech'];
    if (unprompted != null && unprompted is! bool) {
      throw RulesFormatException(
        '$file: defaults.voice.acceptUnpromptedSpeech: true 또는 false여야 합니다',
      );
    }
    return VoiceListening(
      hintRepeats: value('hintRepeats', base.hintRepeats),
      commandDelay: Duration(
        milliseconds: value('commandDelayMs', base.commandDelay.inMilliseconds),
      ),
      speakTimeout: Duration(
        seconds: value('speakTimeoutSeconds', base.speakTimeout.inSeconds),
      ),
      minPhraseLength: value('minPhraseLength', base.minPhraseLength),
      acceptUnpromptedSpeech:
          (unprompted as bool?) ?? base.acceptUnpromptedSpeech,
    );
  }

  static NumRange<int> _intRange(Object? v, String path, {int minAllowed = 0}) {
    final m = _map(v, path);
    final range = NumRange<int>(
      defaultValue: _int(m['default'], '$path.default'),
      min: _int(m['min'], '$path.min'),
      max: _int(m['max'], '$path.max'),
    );
    _checkRange(range, path);
    if (range.min < minAllowed && minAllowed > 0) {
      throw RulesFormatException('$path: min은 $minAllowed 이상이어야 합니다');
    }
    return range;
  }

  static NumRange<double> _doubleRange(Object? v, String path) {
    final m = _map(v, path);
    final range = NumRange<double>(
      defaultValue: _double(m['default'], '$path.default'),
      min: _double(m['min'], '$path.min'),
      max: _double(m['max'], '$path.max'),
    );
    _checkRange(range, path);
    if (range.min <= 0) {
      throw RulesFormatException('$path: min은 0보다 커야 합니다');
    }
    return range;
  }

  static void _checkRange(NumRange<num> r, String path) {
    if (r.min > r.max || r.defaultValue < r.min || r.defaultValue > r.max) {
      throw RulesFormatException('$path: min ≤ default ≤ max여야 합니다');
    }
  }

  // ── voice-commands.yaml ──

  static VoiceRules _voice(Map<String, Object?> root) {
    const file = 'voice-commands.yaml';
    final screens = _map(root['screens'], '$file: screens');
    final result = <String, ScreenVoiceRules>{};
    for (final name in requiredScreens) {
      if (!screens.containsKey(name)) {
        throw RulesFormatException('$file: 화면 "$name"이 없습니다');
      }
    }
    for (final entry in screens.entries) {
      final path = '$file: screens.${entry.key}';
      result[entry.key] = _screen(_map(entry.value, path), path);
    }
    return VoiceRules(result);
  }

  static ScreenVoiceRules _screen(Map<String, Object?> m, String path) {
    final intro = m['intro'] == null
        ? const <Object?>[]
        : _list(m['intro'], '$path.intro');
    final commands = m['commands'] == null
        ? const <Object?>[]
        : _list(m['commands'], '$path.commands');
    final dynamic = m['dynamicCommands'] == null
        ? const <Object?>[]
        : _list(m['dynamicCommands'], '$path.dynamicCommands');
    final wait = m['waitBeforeHintMs'];
    final repeats = m['hintRepeats'];
    if (wait != null && (wait is! int || wait < 0)) {
      throw RulesFormatException('$path.waitBeforeHintMs: 0 이상의 정수여야 합니다');
    }
    if (repeats != null && (repeats is! int || repeats < 0)) {
      throw RulesFormatException('$path.hintRepeats: 0 이상의 정수여야 합니다');
    }
    return ScreenVoiceRules(
      intro: [
        for (var i = 0; i < intro.length; i++)
          _line(_map(intro[i], '$path.intro[$i]'), '$path.intro[$i]'),
      ],
      hint: m['hint'] == null ? null : _str(m['hint'], '$path.hint'),
      waitBeforeHintMs: wait as int?,
      hintRepeats: repeats as int?,
      commands: [
        for (var i = 0; i < commands.length; i++)
          _command(
            _map(commands[i], '$path.commands[$i]'),
            '$path.commands[$i]',
          ),
      ],
      dynamicCommands: [
        for (var i = 0; i < dynamic.length; i++)
          _dynamic(
            _map(dynamic[i], '$path.dynamicCommands[$i]'),
            '$path.dynamicCommands[$i]',
          ),
      ],
    );
  }

  static VoiceLineRule _line(Map<String, Object?> m, String path) =>
      VoiceLineRule(
        _str(m['text'], '$path.text'),
        cue: m['cue'] == null ? null : _str(m['cue'], '$path.cue'),
        when: m['when'] == null ? null : _str(m['when'], '$path.when'),
      );

  static List<String> _phrases(Object? v, String path) {
    final list = _list(v, path);
    if (list.isEmpty) throw RulesFormatException('$path: 말이 하나도 없습니다');
    return [for (var i = 0; i < list.length; i++) _str(list[i], '$path[$i]')];
  }

  static VoiceCommandRule _command(Map<String, Object?> m, String path) =>
      VoiceCommandRule(
        id: _str(m['id'], '$path.id'),
        phrases: _phrases(m['phrases'], '$path.phrases'),
        say: m['say'] == null ? null : _str(m['say'], '$path.say'),
      );

  static DynamicCommandRule _dynamic(Map<String, Object?> m, String path) {
    final source = _str(m['source'], '$path.source');
    if (source != 'places' && source != 'tours') {
      throw RulesFormatException('$path.source: places나 tours여야 합니다');
    }
    return DynamicCommandRule(
      idPrefix: _str(m['idPrefix'], '$path.idPrefix'),
      source: source,
      phrases: _phrases(m['phrases'], '$path.phrases'),
    );
  }
}
