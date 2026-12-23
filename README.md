# G-Mate

temi 로봇 위에서 동작하는 광주소프트웨어마이스터고 안내 Android 앱입니다. 방문객은 화면이나 말로 원하는 장소를 골라 로봇을 따라가고, 학교 투어 코스를 돌며 장소 설명을 듣습니다. 장소 이동과 투어는 temi 센터에서 만든 시퀀스로 관리하고, 선생님과 관리자는 관리 모드(설정)에서 안내 지역, 이동 속도, 화면 테마, 음성, PIN을 설정합니다.

> 앱 기능은 에뮬레이터(가짜 로봇)에서 모두 동작합니다. temi 실기 연결과 학교 지도 등록은 아직입니다. 남은 일은 [temi 실기 연결](docs/temi-setup.md)에 정리했습니다.

## 기능

### 방문객

| 기능 | 내용 |
| --- | --- |
| 홈 | 인사말과 시계, 메뉴 세 줄(학교 개요, 길 찾기, 학교 투어). 인사를 읽어 주고 말로도 고를 수 있음 |
| 길 찾기 | 장소 선택(센터 `이동` 시퀀스 목록, 검색) → 장소 확인(사진과 설명) → 이동 중(시퀀스 재생, 안내 중지) → 도착(설명, 마침). 안내를 마치고 10초 동안 아무 입력이 없으면 홈으로 |
| 학교 투어 | 코스 선택(센터 `투어` 시퀀스 목록) → 코스 확인 → 시퀀스 재생(몇 단계째인지 진행 표시) → 투어 끝. 재생 오류 시 다시 시도, 중지 |
| 학교 개요 | 학교 소개 웹 페이지(학과, 배우는 것, 학교 홈페이지·입학 안내 링크와 QR 코드). 링크는 앱 안 웹 화면으로 엶 |
| 음성 안내·음성 명령 | 화면마다 읽을 말과 할 수 있는 말을 안내하고 temi 음성 인식으로 명령을 들음. 듣는 중에는 오른쪽 위에 작은 동그라미, 알아들으면 그 말을 말풍선으로 잠깐 보여 준 뒤 수행 |

### 관리 모드

홈의 인사말을 3초 길게 누르고 PIN(기본 `0000`)을 넣어 들어갑니다.

| 기능 | 내용 |
| --- | --- |
| 지역 | 이 temi가 안내할 지역(시퀀스 태그로 만든 `1층 내부` 등). 고른 지역의 장소·투어만 보임 |
| 이동 속도·화면 테마 | 이동 속도는 0.1~1.5 m/s를 0.1씩(또는 느리게 0.4·보통 0.7·빠르게 1.0), 화면 테마는 어둡게·밝게. 바로 적용되고 저장됨 |
| 음성 설정 | 목소리, 속도, 높낮이, 음량(temi에 적용), 명령 기다리는 시간 |
| PIN 변경 | 지금 PIN 확인 후 새 PIN 두 번 입력 |

장소와 투어는 앱에 저장하지 않고 센터 시퀀스를 읽습니다. 지역·이동 속도·화면 테마와 음성 설정은 기기 DB(drift)에, PIN은 flutter_secure_storage에 저장해 앱을 다시 켜도 남습니다.

## 구조

```
화면(위젯) → Bloc/Cubit → Repository(drift DB)
                        → RobotController ─┬─ FakeRobotController (기본값, 로봇 없이 개발)
                                           └─ TemiRobotController → MethodChannel/EventChannel
                                                                   → Kotlin TemiBridge → temi SDK
```

- Flutter(Dart) · Clean Architecture · flutter_bloc · get_it · go_router · drift
- temi SDK `com.robotemi:sdk:1.138.0` (Kotlin 브리지: 이동, 정지, 말하기, 음성 인식, 위치 목록·저장·삭제)
- 기능 폴더: `home`, `place`, `guide`, `tour`, `school`, `speech`, `admin`

## 시작하기

```bash
flutter pub get
flutter run                                     # 가짜 로봇으로 실행 (기본값)
flutter run --dart-define=USE_FAKE_ROBOT=false  # temi 실기 브리지 사용 (장소·코스는 센터 시퀀스)
```

개발용 빌드에서 가짜 로봇을 쓰면 왼쪽 아래 마이크 버튼으로 말을 글로 넣어 음성 명령을 흉내 낼 수 있습니다.

```bash
dart format lib test
flutter analyze
flutter test
```

DB 표를 바꾼 뒤에는 `dart run build_runner build`로 `app_database.g.dart`를 다시 만듭니다.

## 규칙 파일(YAML)

음성 명령(`voice-commands.yaml`), 태그 규칙(`tag-rules.yaml`), 설정 기본값(`app-defaults.yaml`)의 정본은 규칙 저장소 [G-Mate-Documents](https://github.com/G-Mate/G-Mate-Documents)입니다. 앱은 켜질 때 `main`의 raw 파일을 받아 구조를 검사한 뒤 저장하고, 못 받으면 저장본, 없으면 `assets/rules/`의 기본 사본을 씁니다(오프라인이어도 동작). 기본 사본은 규칙 저장소와 같은 값으로 맞춰 둡니다. 받는 주소는 `--dart-define=RULES_BASE_URL=https://raw.githubusercontent.com/G-Mate/G-Mate-Documents/<브랜치 또는 태그>`로 바꿀 수 있습니다. 관리 모드 설정의 [규칙 파일]에서 파일마다(또는 모두) 규칙 저장소에서 직접 받고 지금 쓰는 파일의 내용을 볼 수 있습니다.

## 문서

- [센터 태그 작성 규칙](docs/center-tags.md): 시퀀스 태그와 zone 규칙 요약(정본은 Notion)
- [음성 듣기·거르기 구현](docs/voice-rules.md): 앱 코드가 정하는 부분(규칙 정본은 규칙 저장소)
- [temi 실기 연결](docs/temi-setup.md): 지도 등록부터 장소 설정까지 순서와 남은 일
- [Git 컨벤션](docs/conventions/git.md)
- [프로젝트 규칙](docs/conventions/project-rules.md)
- [디자인 시스템](docs/design-system.md)
- [작업 기록](docs/worklog.md): Notion "G-Mate > v1"로 옮기기 전 임시 기록
- [설계안](https://claude.ai/code/artifact/4587d550-0734-4a9e-b9e7-7872be0943ec)
