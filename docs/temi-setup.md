# temi 실기 연결

temi에 앱을 올려 실제로 안내하기까지의 순서와, 코드에 아직 없는 것을 정리합니다. 실기에서 확인하면 이 문서를 고칩니다.

## 지금 되어 있는 것

장소 이동과 투어는 temi 센터(조직 Gleave)에서 만든 **시퀀스**로 관리합니다. 이동, 안내 멘트(TTS), 영상은 시퀀스 안에서 정하고, 앱은 시퀀스 목록을 불러와 보여 주고 id로 재생하며 진행만 표시합니다. 시퀀스는 조직 안 모든 temi에 공유되고 temi에 저장돼 오프라인에서도 id로 부를 수 있습니다.

- Kotlin `TemiBridge`가 temi SDK로 `getAllSequences(tags)`, `playSequence(id, withoutUI = true)`, `controlSequence(STOP)`, `speak`, `cancelAllTtsRequests`, `askQuestion`, `finishConversation`을 부르고, 준비·시퀀스 재생 상태와 단계·TTS 상태·알아들은 말·대화 상태를 `gmate/robot/events`로 보냅니다.
- 센터 시퀀스 태그: 길 찾기는 `이동`, 학교 투어는 `투어`(`lib/core/robot/robot_sequence.dart`의 `placeSequenceTag`, `tourSequenceTag`). 태그가 맞는 시퀀스가 장소·코스 목록에 나옵니다.
- 장소 이름은 시퀀스 이름에서 태그 단어를 뺀 이름, 분류는 이동을 뺀 태그(예: 1층), 설명은 시퀀스 설명입니다.
- 진행은 `OnSequencePlayStatusChangedListener`가 알려 주는 상태(준비·재생·IDLE·오류)와 단계(`onSequenceStepChanged`)로 보여 줍니다. 재생 중 IDLE이 오면 끝난 것으로 보고 도착(투어는 투어 끝)으로 넘어갑니다.
- `onRobotReady(true)` 전에는 명령을 `NOT_READY` 오류로 거절합니다. 에뮬레이터에서 `USE_FAKE_ROBOT=false`로 켜면 홈에 '로봇 연결 안 됨'이 뜨고 앱은 정상 동작합니다.
- 매니페스트에 temi 스킬 메타데이터, 키오스크 선언과 `OVERRIDE_NLU`가 있습니다.

## 이동 중 지도

이동 중 화면은 temi 내장 지도를 앱에서 보기 좋게 가공해 그립니다(앱이 따로 그린 평면도는 쓰지 않습니다).

- Kotlin `TemiBridge`가 `getMapData()`(격자 이미지, 해상도, 원점, 저장 위치)를 읽어 통행 가능한 곳은 흰색, 벽은 남색, 탐색하지 않은 곳은 투명으로 칠한 PNG로 만들어 보냅니다. 작은 점 잡음 덩어리는 지우고, 통행 영역의 작은 구멍·틈을 메우고 좁은 돌기를 지운 뒤 벽을 둘레의 일정한 굵기 외곽선으로 다시 만들고, 건물 복도 방향에 맞춰 돌리되 학교 배치도와 같은 방향(본관이 위, 금봉관이 왼쪽, 동행관이 오른쪽)이 되도록 돌림을 고르고(`TARGET_ROTATION_DEGREES`, 저장 위치 좌표를 배치도에 맞춰 구한 값이라 지도를 새로 만들면 다시 맞춤), 절반 크기로 줄여 가장자리를 부드럽게 한 뒤 빈 둘레를 잘라 냅니다.
- 로봇 위치는 `OnCurrentPositionChangedListener` 좌표(미터)를 `RobotMap.toImage`로 이미지 픽셀로 바꿔 덧그립니다. 변환에 원점·해상도·자른 위치와 돌림·줄임 변환값을 함께 받습니다.
- 목적지는 현재 층(`getCurrentFloor()`)에 저장된 위치 이름이 장소 이름과 같거나 서로 포함될 때 그 위치 좌표에 찍습니다. 센터 시퀀스 이름과 temi 저장 위치 이름이 다르면 목적지 점은 없고 로봇 위치만 보입니다.
- 지도와 위치를 읽으려면 temi 지도 권한(`com.robotemi.permission.map`)이 필요해 매니페스트에 선언하고, 처음 실행하면 temi 화면에 허용 창이 뜹니다.
- 지도 품질은 temi 지도를 만든 품질에 달려 있습니다. 복도를 닫힌 고리로 스캔하고 지도 편집기에서 잡음을 지우면 앱 가공 결과도 깔끔해집니다.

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
| 지도 위치 확인 | 로봇이 움직일 때 지도 위 위치와 방향이 맞게 따라가는지 실기에서 확인하지 못함 (정지 상태에서는 좌표가 0으로 옴) | 시퀀스를 재생해 이동 중 좌표·방향·Y축 방향을 확인 |
| 다른 층 장소 | 1층만 안내. 다른 층 장소를 물으면 찾지 못함 | 필요해지면 위치를 말로 알려 주거나 엘리베이터까지 안내할지 정함 |
| 음성 설정 적용 | 목소리·속도·높낮이·음량은 저장만 되고 `speak`에는 글만 넘김(명령 기다리는 시간만 쓰임) | temi TTS가 지원하는 항목을 실기에서 확인한 뒤 브리지로 넘기고, 지원하지 않는 항목은 화면에서 뺌 |

## 실기에서 확인할 것

- `onRobotReady`, 시퀀스 재생 상태(준비 → 재생 → IDLE, 오류)와 단계 이벤트가 앱 화면 흐름과 맞는지
- `getAllSequences`가 오프라인에서도 센터 시퀀스를 돌려주는지
- 한국어 TTS와 `askQuestion` 음성 인식, `OVERRIDE_NLU`로 알아들은 말이 앱으로 오는지
- 학교 개요 웹 화면이 temi 태블릿에서 잘리지 않는지
