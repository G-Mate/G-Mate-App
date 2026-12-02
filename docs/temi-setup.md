# temi 실기 연결

temi에 앱을 올려 실제로 안내하기까지의 순서와, 코드에 아직 없는 것을 정리합니다. 실기에서 확인하면 이 문서를 고칩니다.

## 지금 되어 있는 것

장소 이동과 투어는 temi 센터(조직 Gleave)에서 만든 **시퀀스**로 관리합니다. 이동, 안내 멘트(TTS), 영상은 시퀀스 안에서 정하고, 앱은 시퀀스 목록을 불러와 보여 주고 id로 재생하며 진행만 표시합니다. 시퀀스는 조직 안 모든 temi에 공유되고 temi에 저장돼 오프라인에서도 id로 부를 수 있습니다.

- Kotlin `TemiBridge`가 temi SDK로 `getAllSequences(tags)`, `playSequence(id, withoutUI = true)`, `controlSequence(STOP)`, `speak`, `cancelAllTtsRequests`, `askQuestion`, `finishConversation`을 부르고, 준비·시퀀스 재생 상태와 단계·TTS 상태·알아들은 말·대화 상태를 `gmate/robot/events`로 보냅니다.
- 센터 시퀀스 태그: 길 찾기는 `이동`, 학교 투어는 `투어`(`lib/core/robot/robot_sequence.dart`의 `placeSequenceTag`, `tourSequenceTag`). 태그가 맞는 시퀀스가 장소·코스 목록에 나옵니다.
- 장소 이름은 시퀀스 이름 그대로 쓰고, 설명은 시퀀스 설명을 씁니다. 시퀀스 이름이 1층 평면도의 방 이름(예: `교장실`, `보건실`)과 같으면 이동 중 화면 지도에 그 방과 경로를 그리고, 다르면 평면도 전체만 보여 줍니다.
- 진행은 `OnSequencePlayStatusChangedListener`가 알려 주는 상태(준비·재생·IDLE·오류)와 단계(`onSequenceStepChanged`)로 보여 줍니다. 재생 중 IDLE이 오면 끝난 것으로 보고 도착(투어는 투어 끝)으로 넘어갑니다.
- `onRobotReady(true)` 전에는 명령을 `NOT_READY` 오류로 거절합니다. 에뮬레이터에서 `USE_FAKE_ROBOT=false`로 켜면 홈에 '로봇 연결 안 됨'이 뜨고 앱은 정상 동작합니다.
- 매니페스트에 temi 스킬 메타데이터, 키오스크 선언과 `OVERRIDE_NLU`가 있습니다.

## 1층 지도

temi는 층을 오가지 못해서 학교 배치도 중 **1층(본관 1F + 실습동 1F)만** 지도로 만듭니다. 이동 중 화면의 평면도(`lib/core/floor_plan/first_floor_layout.dart`)도 1층 기준입니다. 충전 위치(`home base`)는 본관 가운데 출입문 앞 복도로 두는 것을 기준으로 평면도 출발점을 잡았습니다. 다른 곳에 두면 `FirstFloorLayout.homeBase`를 고칩니다.

센터에서 이동 시퀀스를 만들 때 이름을 아래 방 이름과 같게 하면 지도에 그 방까지 경로가 그려집니다(띄어쓰기는 무시). 방 칸에 두 줄로 적힌 이름(예: `보건실`/`상담실`)은 한 줄만 써도 맞습니다.

| 평면도 방 이름 | 건물 |
| --- | --- |
| 행정실, 교무실, 교장실, 교감실, 보건실, 방송실, 커뮤니티존, 화장실, 엘리베이터 | 본관 |
| AI서비스구현실습실, 체력단련실, 인쇄실 | 실습동 |

## 개발 환경 (Flutter 3.32)

이 temi(rk3288)는 Android 6(API 23)입니다. Flutter 3.35부터는 API 24 미만 기기를 지원하지 않아 `flutter run`이 "Android version (23) on the target device is too old"로 실패하므로, **Flutter 3.32.8(Dart 3.8)** 로 개발합니다. 최소 SDK는 `android/app/build.gradle.kts`의 `minSdk = 23`입니다. 새 기기가 Android 7 이상이 되면 Flutter를 올려도 됩니다. 패키지는 Dart 3.8과 맞는 버전으로 고정했고(`pubspec.lock`), 비공개 이름 매개변수(`required this._x`) 같은 Dart 3.12 문법은 쓰지 않습니다.

## 연결 순서

1. 센터에서 안내할 장소마다 시퀀스를 만들고 `이동` 태그를 붙입니다(이동 + 안내 멘트·영상). 학교 투어는 여러 곳을 도는 시퀀스에 `투어` 태그를 붙입니다.
2. 앱을 실기 모드로 빌드해 temi에 설치합니다.

   ```bash
   fvm flutter run --dart-define=USE_FAKE_ROBOT=false
   ```

3. 앱을 켜고 홈 로봇 상태가 '준비됨'으로 바뀌는지 봅니다.
4. 길 찾기 장소 목록과 학교 투어 코스 목록에 시퀀스가 나오는지, 고르면 재생되고 진행이 보이는지 봅니다.

## 아직 없는 것 (실기 전에 정할 일)

| 항목 | 지금 | 할 일 |
| --- | --- | --- |
| 재생 화면 | `playSequence(id, withoutUI = true)`로 temi 재생 화면 없이 재생하도록 요청함 | 실기에서 앱 화면이 가려지지 않는지 확인. 가리면 다른 방법을 정함 |
| 투어 태그 | 투어 시퀀스는 `투어` 태그로 구분함 | 센터에서 쓰는 태그와 다르면 `tourSequenceTag`를 맞춤 |
| 층 지도 | 이동 중 화면의 지도는 배치도로 그린 1층 평면도이고, 로봇 위치는 시퀀스 단계 진행률로 경로 위에 놓음 | temi 좌표를 SDK로 받을 수 있는지 실기에서 확인 후 실제 위치로 교체 |
| 다른 층 장소 | 1층만 안내. 다른 층 장소를 물으면 찾지 못함 | 필요해지면 위치를 말로 알려 주거나 엘리베이터까지 안내할지 정함 |
| 음성 설정 적용 | 목소리·속도·높낮이·음량은 저장만 되고 `speak`에는 글만 넘김(명령 기다리는 시간만 쓰임) | temi TTS가 지원하는 항목을 실기에서 확인한 뒤 브리지로 넘기고, 지원하지 않는 항목은 화면에서 뺌 |

## 실기에서 확인할 것

- `onRobotReady`, 시퀀스 재생 상태(준비 → 재생 → IDLE, 오류)와 단계 이벤트가 앱 화면 흐름과 맞는지
- `getAllSequences`가 오프라인에서도 센터 시퀀스를 돌려주는지
- 한국어 TTS와 `askQuestion` 음성 인식, `OVERRIDE_NLU`로 알아들은 말이 앱으로 오는지
- 학교 개요 웹 화면이 temi 태블릿에서 잘리지 않는지
