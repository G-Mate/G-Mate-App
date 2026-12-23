import '../../place/domain/place.dart';
import '../../rules/domain/app_rules.dart';
import '../../rules/domain/voice_rules.dart';
import '../../tour/domain/tour.dart';
import '../domain/voice_script.dart';

/// 화면별 음성 안내 대본. 화면 글과 같은 말을 읽고, 할 수 있는 말을 안내한다.
///
/// 읽을 말과 알아들을 말은 규칙 저장소의 voice-commands.yaml에서 읽는다. 어떤 명령이
/// 무슨 일을 하는지(명령 id)는 화면 코드가 정하므로, 코드가 모르는 id는 무시한다.
/// 장소·코스 이름 명령은 `dynamicCommands`로 센터 시퀀스에서 만든다.
abstract final class VoiceScripts {
  static const guideCommand = 'guide';
  static const tourCommand = 'tour';
  static const overviewCommand = 'overview';
  static const listCommand = 'list';
  static const startCommand = 'start';
  static const cancelCommand = 'cancel';
  static const stopCommand = 'stop';
  static const doneCommand = 'done';

  /// 장소·코스 이름 명령 id 앞부분. 뒤에 시퀀스 id가 붙는다.
  static const placePrefix = 'place:';
  static const tourPrefix = 'tour:';

  /// 화면 이름(voice-commands.yaml의 `screens` 키).
  static const homeScreen = 'home';
  static const placeSelectScreen = 'placeSelect';
  static const placeConfirmScreen = 'placeConfirm';
  static const guidingScreen = 'guiding';
  static const arrivalScreen = 'arrival';
  static const tourSelectScreen = 'tourSelect';
  static const tourConfirmScreen = 'tourConfirm';
  static const tourMovingScreen = 'tourMoving';
  static const tourDoneScreen = 'tourDone';

  /// 화면마다 코드가 아는 명령 id. 이 밖의 id는 무시한다.
  static const knownCommands = <String, Set<String>>{
    homeScreen: {guideCommand, tourCommand, overviewCommand},
    placeSelectScreen: {listCommand},
    placeConfirmScreen: {startCommand, cancelCommand},
    guidingScreen: {stopCommand},
    arrivalScreen: {doneCommand},
    tourSelectScreen: {listCommand},
    tourConfirmScreen: {startCommand, cancelCommand},
    tourMovingScreen: {stopCommand},
    tourDoneScreen: {cancelCommand, doneCommand},
  };

  /// 줄의 `when` 조건 `centerTour`: 센터에서 고른 코스가 있을 때만 읽는다.
  static const centerTourCondition = 'centerTour';

  static ScreenVoiceRules _rules(String screen) =>
      AppRules.current.voice.screens[screen] ?? const ScreenVoiceRules();

  /// `{name}` 같은 자리 표시자를 [vars] 값으로 바꾼다.
  static String _fill(String text, Map<String, String> vars) =>
      text.replaceAllMapped(
        RegExp(r'\{(\w+)\}'),
        (m) => vars[m.group(1)!] ?? m.group(0)!,
      );

  static List<VoiceCommand> _fixedCommands(String screen) {
    final known = knownCommands[screen] ?? const {};
    return [
      for (final c in _rules(screen).commands)
        if (known.contains(c.id)) VoiceCommand(c.id, c.phrases),
    ];
  }

  static List<VoiceCommand> _dynamicCommands(
    String screen,
    String source,
    String prefix,
    Iterable<({String key, String name})> items,
  ) => [
    for (final rule in _rules(screen).dynamicCommands)
      if (rule.source == source && rule.idPrefix == prefix)
        for (final item in items)
          VoiceCommand('$prefix${item.key}', [
            for (final phrase in rule.phrases)
              _fill(phrase, {'name': item.name}),
          ]),
  ];

  static List<VoiceLine> _intro(
    String screen,
    Map<String, String> vars, {
    bool centerTour = false,
  }) => [
    for (final line in _rules(screen).intro)
      if (line.when == null || (line.when == centerTourCondition && centerTour))
        VoiceLine(_fill(line.text, vars), cue: line.cue),
  ];

  static VoiceScript _script(
    String screen, {
    Map<String, String> vars = const {},
    List<VoiceCommand> extraCommands = const [],
    bool centerTour = false,
  }) {
    final rules = _rules(screen);
    final hint = rules.hint;
    final wait = rules.waitBeforeHintMs;
    return VoiceScript(
      intro: _intro(screen, vars, centerTour: centerTour),
      hint: hint == null ? null : _fill(hint, vars),
      commands: [..._fixedCommands(screen), ...extraCommands],
      waitBeforeHint: wait == null ? null : Duration(milliseconds: wait),
      hintRepeats:
          rules.hintRepeats ?? AppRules.current.defaults.listening.hintRepeats,
    );
  }

  /// 명령 [id]를 알아들었을 때 읽을 말([VoiceCommandRule.say]). 없으면 null.
  static String? _say(String screen, String id, Map<String, String> vars) {
    for (final c in _rules(screen).commands) {
      if (c.id == id && c.say != null) return _fill(c.say!, vars);
    }
    return null;
  }

  /// 홈: 인사 → 기다린 뒤 메뉴 안내.
  static VoiceScript get home => _script(homeScreen);

  /// 장소 선택: '길 찾기. 어디로 갈까요?' → 기다린 뒤 장소 목록 안내.
  static VoiceScript placeSelect(List<Place> places) => _script(
    placeSelectScreen,
    extraCommands: _dynamicCommands(placeSelectScreen, 'places', placePrefix, [
      for (final p in places) (key: p.key, name: p.name),
    ]),
  );

  /// 장소 목록을 읽어 주는 말.
  static String placeList(List<Place> places) {
    final names = places.map((p) => p.name).join(', ');
    return _say(placeSelectScreen, listCommand, {'names': names}) ??
        '갈 수 있는 곳은 $names이에요.';
  }

  /// 장소 확인: '과학실. 이곳으로 안내할까요?' → 기다린 뒤 안내 시작·취소 안내.
  static VoiceScript placeConfirm(Place place) =>
      _script(placeConfirmScreen, vars: {'name': place.name});

  /// 이동 중: 출발 멘트 뒤에 '안내 중지'로 멈출 수 있다고 알리고 듣는다.
  /// 그 뒤에도 temi를 불러 '안내 중지'라고 하면 멈춘다.
  static VoiceScript get guiding => _script(guidingScreen);

  /// 도착: 시퀀스가 도착 멘트를 마친 뒤 기다렸다가 마침 안내.
  static VoiceScript get arrival => _script(arrivalScreen);

  /// 코스 선택: '학교 투어. 어떤 코스로 둘러볼까요?' → 가운데 코스 → 기다린 뒤
  /// 코스 목록·코스 이름 안내.
  static VoiceScript tourSelect(List<Tour> tours, Tour? center) => _script(
    tourSelectScreen,
    vars: center == null ? const {} : _tourVars(center),
    centerTour: center != null,
    extraCommands: _dynamicCommands(tourSelectScreen, 'tours', tourPrefix, [
      for (final t in tours) (key: t.key, name: t.name),
    ]),
  );

  static Map<String, String> _tourVars(Tour tour) => {
    'name': tour.name,
    'description': tour.description,
  };

  /// 코스 카드 하나를 읽는 말 (예: '첫 방문 코스. 처음 오신 분이 …').
  static String tourCard(Tour tour) {
    final vars = _tourVars(tour);
    for (final line in _rules(tourSelectScreen).intro) {
      if (line.when == centerTourCondition) return _fill(line.text, vars);
    }
    return '${tour.name}. ${tour.description}';
  }

  /// 코스 목록을 읽어 주는 말.
  static String tourList(List<Tour> tours) {
    final names = tours.map((t) => t.name).join(', ');
    return _say(tourSelectScreen, listCommand, {'names': names}) ??
        '둘러볼 수 있는 코스는 $names이에요.';
  }

  /// 코스 확인: 코스 이름과 소개 → 기다린 뒤 시작·취소 안내.
  static VoiceScript tourConfirm(Tour tour) =>
      _script(tourConfirmScreen, vars: {'name': tour.name});

  /// 투어 시작: 시작하면 '투어 중지'로 멈출 수 있다고 알리고 듣는다.
  static VoiceScript get tourMoving => _script(tourMovingScreen);

  /// 투어 끝: 마침 멘트(시퀀스가 들려 줌) 뒤 기다렸다가 다른 코스·처음으로 안내.
  static VoiceScript get tourDone => _script(tourDoneScreen);
}
