import 'dart:async';
import 'dart:math' show Point;

import 'robot_controller.dart';
import 'robot_event.dart';
import 'robot_map.dart';
import 'robot_sequence.dart';
import 'robot_speed.dart';
import 'robot_zones.dart';

/// 로봇 없이 개발할 때 쓰는 예시 시퀀스.
final fakeSequences = [
  RobotSequence(
    id: 'fake-science-lab',
    name: '과학실',
    description: '실험 수업을 하는 과학실이에요. 실험 도구와 안전 장비가 있어요.',
    tags: [placeSequenceTag, '1층', '실내'],
    stepCount: 3,
  ),
  RobotSequence(
    id: 'fake-library',
    name: '도서관',
    description: '책을 읽고 빌릴 수 있는 곳이에요.',
    tags: [placeSequenceTag, '1층', '실내'],
    stepCount: 3,
  ),
  RobotSequence(
    id: 'fake-teachers-office',
    name: '교무실',
    description: '선생님들이 계신 곳이에요.',
    tags: [placeSequenceTag, '1층', '실내'],
    stepCount: 3,
  ),
  RobotSequence(
    id: 'fake-playground',
    name: '운동장',
    description: '체육 수업과 행사를 하는 넓은 운동장이에요.',
    tags: [placeSequenceTag, '1층', '실외'],
    stepCount: 3,
  ),
  RobotSequence(
    id: 'fake-first-visit',
    name: '첫 방문 코스',
    description: '처음 오신 분을 위한 대표 장소 투어예요.',
    tags: [tourSequenceTag, '1층'],
    stepCount: 6,
  ),
];

/// 로봇 없이 개발할 때 쓰는 예시 zone·위치. 건물 안쪽 zone `내부`(0..10)와
/// 바깥 zone `외부`(10..20)를 그리고, 장소 이름과 같은 위치를 그 안에 둔다.
const fakeZoneMap = RobotZoneMap(
  mapName: '1floor',
  zones: [
    RobotZone(
      name: '내부',
      points: [Point(0, 0), Point(10, 0), Point(10, 10), Point(0, 10)],
    ),
    RobotZone(
      name: '외부',
      points: [Point(10, 0), Point(20, 0), Point(20, 10), Point(10, 10)],
    ),
  ],
  locations: [
    RobotLocation(name: '과학실', x: 2, y: 2),
    RobotLocation(name: '도서관', x: 5, y: 3),
    RobotLocation(name: '교무실', x: 8, y: 7),
    RobotLocation(name: '운동장', x: 15, y: 5),
  ],
);

/// 로봇 없이 개발할 때 쓰는 예시 지도: 지금은 센터에 1층 지도만 있다.
const fakeMaps = [RobotMap(id: 'fake-map-1f', name: '1floor')];

/// 로봇 없이 화면과 로직을 개발하기 위한 가짜 컨트롤러.
///
/// 시퀀스는 PREPARING → PLAYING → 단계 → IDLE을 [stepDelay] 간격으로 흉내 내고,
/// 없는 시퀀스를 재생하면 ERROR를 보낸다. 말하기는 [stepDelay] 뒤에 끝난다.
/// 음성 인식은 [hearSpeech]로 방문객의 말을 흉내 낸다.
class FakeRobotController implements RobotController {
  FakeRobotController({
    List<RobotSequence>? sequences,
    this.maps = fakeMaps,
    this.zoneMap = fakeZoneMap,
    this.stepDelay = const Duration(milliseconds: 500),
    this.listenDuration = const Duration(seconds: 5),
  }) : sequences = sequences ?? fakeSequences;

  /// 센터에서 받은 것처럼 돌려주는 시퀀스.
  final List<RobotSequence> sequences;

  /// 센터에서 받은 것처럼 돌려주는 지도.
  final List<RobotMap> maps;

  /// 지금 지도의 zone과 위치.
  final RobotZoneMap zoneMap;

  /// [loadMap]으로 불러온 지도 id를 부른 순서대로 담는다. 테스트에서 확인한다.
  final loadedMaps = <String>[];
  final Duration stepDelay;
  String? _playing;

  /// [askQuestion] 뒤에 아무 말이 없으면 듣기를 그만두기까지의 시간.
  final Duration listenDuration;

  final _events = StreamController<RobotEvent>.broadcast();
  Timer? _moveTimer;

  /// 아직 끝나지 않은 말과 그 말을 끝내는 타이머.
  final _speaking = <(String, Timer)>[];
  Timer? _listenTimer;

  /// [askQuestion]으로 읽는 중인 말. 다 읽으면 듣기 시작한다.
  (String, Timer)? _asking;

  @override
  Stream<RobotEvent> get events => _events.stream;

  @override
  Future<bool> isReady() async => true;

  @override
  Future<List<RobotSequence>> getSequences({required String tag}) async => [
    for (final s in sequences)
      if (s.tags.contains(tag)) s,
  ];

  @override
  Future<List<RobotMap>> getMaps() async => maps;

  @override
  Future<void> loadMap(String mapId) async => loadedMaps.add(mapId);

  @override
  Future<RobotZoneMap> getZoneMap() async => zoneMap;

  @override
  Future<String> describeMaps() async => [
    for (final m in maps) '지도 ${m.id} (${m.name})',
    for (final z in zoneMap.zones) 'zone ${z.name} (꼭짓점 ${z.points.length}개)',
  ].join('\n');

  @override
  Future<void> playSequence(String id) async {
    _moveTimer?.cancel();
    final sequence = sequences.where((s) => s.id == id).firstOrNull;
    if (sequence == null) {
      _emitSequence(id, SequenceStatus.error);
      return;
    }
    _emitSequence(id, SequenceStatus.preparing);
    // 단계마다 stepDelay씩 걸려 시퀀스 단계 수만큼 지나면 끝난다.
    final total = sequence.stepCount;
    var step = 0;
    _playing = id;
    _moveTimer = Timer.periodic(stepDelay, (timer) {
      if (step == 0) _emitSequence(id, SequenceStatus.playing);
      if (step < total) {
        _events.add(
          SequenceStepChanged(sequenceId: id, step: ++step, totalSteps: total),
        );
      } else {
        timer.cancel();
        _playing = null;
        _emitSequence(id, SequenceStatus.idle);
      }
    });
  }

  @override
  Future<void> stopSequence() async {
    _moveTimer?.cancel();
    final id = _playing;
    _playing = null;
    if (id != null) _emitSequence(id, SequenceStatus.idle);
  }

  @override
  Future<void> speak(String text) async => _speak(text);

  (String, Timer) _speak(String text, {void Function()? then}) {
    _events.add(TtsStatusChanged(text: text, status: TtsStatus.started));
    late final (String, Timer) entry;
    entry = (
      text,
      Timer(stepDelay, () {
        _speaking.remove(entry);
        if (_events.isClosed) return;
        _events.add(TtsStatusChanged(text: text, status: TtsStatus.completed));
        then?.call();
      }),
    );
    _speaking.add(entry);
    return entry;
  }

  @override
  Future<void> cancelSpeech() async {
    _asking = null;
    for (final (text, timer) in [..._speaking]) {
      timer.cancel();
      _events.add(TtsStatusChanged(text: text, status: TtsStatus.cancelled));
    }
    _speaking.clear();
  }

  @override
  Future<void> askQuestion(String text) async {
    _asking = _speak(
      text,
      then: () {
        _emitConversation(ConversationStatus.listening);
        _listenTimer?.cancel();
        _listenTimer = Timer(listenDuration, () {
          _emitConversation(ConversationStatus.idle);
        });
      },
    );
  }

  @override
  Future<void> finishConversation() async {
    _cancelAsk();
    if (_listenTimer?.isActive ?? false) {
      _listenTimer!.cancel();
      _emitConversation(ConversationStatus.idle);
    }
  }

  /// 방문객이 [text]라고 말한 것처럼 알아들은 결과를 보낸다.
  void hearSpeech(String text) {
    _cancelAsk();
    _listenTimer?.cancel();
    _events.add(AsrResultReceived(text));
    _emitConversation(ConversationStatus.idle);
  }

  /// 묻는 말을 아직 읽고 있으면 멈춰서 듣기로 넘어가지 않게 한다.
  void _cancelAsk() {
    final asking = _asking;
    _asking = null;
    if (asking != null && _speaking.remove(asking)) {
      asking.$2.cancel();
      _events.add(
        TtsStatusChanged(text: asking.$1, status: TtsStatus.cancelled),
      );
    }
  }

  /// [setGoToSpeed]로 마지막에 정한 이동 속도. 테스트에서 확인한다.
  RobotSpeed? goToSpeed;

  /// [setTtsVoice]로 마지막에 정한 목소리. 테스트에서 확인한다.
  ({bool male, double speed, int pitch, int volume})? ttsVoice;

  @override
  Future<void> setGoToSpeed(RobotSpeed speed) async => goToSpeed = speed;

  @override
  Future<void> setTtsVoice({
    required bool male,
    required double speed,
    required int pitch,
    required int volume,
  }) async =>
      ttsVoice = (male: male, speed: speed, pitch: pitch, volume: volume);

  /// [exitApp]을 부른 횟수. 테스트에서 확인한다.
  int exitCount = 0;

  /// [exitApp]을 홈 지정 해제와 함께 부른 횟수.
  int exitResetHomeCount = 0;

  @override
  Future<void> exitApp({bool resetHome = false}) async {
    exitCount++;
    if (resetHome) exitResetHomeCount++;
  }

  @override
  Future<void> dispose() async {
    _moveTimer?.cancel();
    _listenTimer?.cancel();
    for (final (_, timer) in _speaking) {
      timer.cancel();
    }
    await _events.close();
  }

  void _emitSequence(String id, SequenceStatus status) {
    if (_events.isClosed) return;
    _events.add(SequenceStatusChanged(sequenceId: id, status: status));
  }

  void _emitConversation(ConversationStatus status) {
    if (_events.isClosed) return;
    _events.add(ConversationStatusChanged(status));
  }
}
