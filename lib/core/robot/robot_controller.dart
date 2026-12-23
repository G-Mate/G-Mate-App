import 'robot_event.dart';
import 'robot_map.dart';
import 'robot_speed.dart';
import 'robot_sequence.dart';
import 'robot_zones.dart';

/// temi 호출을 한곳에 모은 추상화. 화면과 도메인은 이 타입만 의존한다.
///
/// 구현은 실기용 `TemiRobotController`와 개발용 `FakeRobotController` 두 가지다.
abstract interface class RobotController {
  /// 시퀀스 재생·음성 등 로봇 이벤트.
  Stream<RobotEvent> get events;

  /// `onRobotReady(true)`를 받았는지. false면 다른 호출을 하지 않는다.
  Future<bool> isReady();

  /// 센터에서 만든 시퀀스 중 [tag] 태그가 붙은 것. 오프라인에서도 로컬 저장본을 돌려준다.
  Future<List<RobotSequence>> getSequences({required String tag});

  /// temi 센터에 등록된 지도 목록. 층마다 지도 하나다. 로봇이 준비되지 않았으면 빈 목록.
  Future<List<RobotMap>> getMaps();

  /// [mapId] 지도로 바꿔 불러온다. 층을 고를 때 쓴다.
  Future<void> loadMap(String mapId);

  /// 지금 불러온 지도의 zone과 위치(좌표). 읽지 못하면 빈 값이다.
  Future<RobotZoneMap> getZoneMap();

  /// 지도·층·위치 정보를 글로 돌려준다. temi가 zone 같은 분류를 주는지
  /// 실기에서 확인하는 진단용이다.
  Future<String> describeMaps();

  /// [id] 시퀀스를 재생한다 (temi 재생 화면 없이). 진행은 [SequenceStatusChanged]와
  /// [SequenceStepChanged]로 알 수 있다.
  Future<void> playSequence(String id);

  /// 재생 중인 시퀀스를 멈춘다.
  Future<void> stopSequence();

  /// [text]를 읽기 시작한다. 진행은 [TtsStatusChanged]로 알 수 있다.
  Future<void> speak(String text);

  /// 읽고 있거나 읽으려고 기다리는 말을 모두 멈춘다.
  Future<void> cancelSpeech();

  /// [text]를 읽은 뒤 방문객의 말을 듣는다 (temi `askQuestion`).
  /// 알아들은 말은 [AsrResultReceived], 듣기 상태는 [ConversationStatusChanged]로 온다.
  Future<void> askQuestion(String text);

  /// 듣고 있던 것을 멈춘다.
  Future<void> finishConversation();

  /// temi가 장소로 이동하는 빠르기를 정한다 (temi `setCurrentGoToSpeed`, SETTINGS 권한).
  /// [tenths]는 0.1 m/s 단위 정수다(7 = 0.7 m/s, [GoToSpeed] 범위).
  /// 권한이 없으면 temi에 허용을 요청하고 오류를 던지며, 허용하면 받아 둔 값이 적용된다.
  Future<void> setGoToSpeed(int tenths);

  /// 읽는 목소리와 음량을 정한다 (temi `setTtsVoice`, `setVolume`, SETTINGS 권한).
  /// 목소리 설정은 Global 버전 temi만 지원한다.
  Future<void> setTtsVoice({
    required bool male,
    required double speed,
    required int pitch,
    required int volume,
  });

  /// 키오스크를 풀고 앱을 닫아 temi 홈으로 돌아간다.
  /// 키오스크 앱은 홈 화면을 대신하므로, 풀지 않고 닫으면 곧바로 다시 열린다.
  ///
  /// [resetHome]이면 temi 홈 화면 지정도 기본으로 되돌린다. 이 앱이 홈 앱으로
  /// 남아 있으면 닫아도 temi가 다시 열기 때문이다.
  Future<void> exitApp({bool resetHome = false});

  Future<void> dispose();
}
