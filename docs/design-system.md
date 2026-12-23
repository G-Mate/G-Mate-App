# 디자인 시스템

temi 머리 태블릿(가로, 1280x800 기준)을 서서 보고 누르는 키오스크 화면입니다. 디자인 캔버스(G-Mate 디자인 캔버스)에서 확정한 값을 코드에 옮겼고, 캔버스와 이 문서가 다르면 캔버스가 맞습니다. 대상은 디지털 기기가 서툰 사람이므로 **접근성(큰 글자, 큰 터치 영역)이 장식보다 먼저**입니다. 사진이 화면의 중심이고, 그림자·그라데이션·유리 같은 장식은 쓰지 않습니다.

## 토큰

| 파일 | 내용 |
| --- | --- |
| `lib/core/theme/app_colors.dart` | `AppPalette.dark`/`light`(바탕, 글자, 보조 글자, 선, 면, 세그먼트)와 두 테마가 같이 쓰는 `AppColors`(파랑 `#3E6AE1`, 위험 `#C9252D`, 성공 `#2FBF71`, 사진 위 글자·가림 색) |
| `lib/core/theme/app_typography.dart` | 글자 크기. 큰 제목 88/72/52, 화면 제목 46, 본문 28/24/22, 제목 굵기 600, Pretendard |
| `lib/core/theme/app_dimens.dart` | 간격, 모서리(12), 버튼 높이(88/72/48), 패널 여백 48 |
| `lib/core/theme/app_semantic_colors.dart` | `ColorScheme`에 없는 의미 색 (`ThemeExtension`), `context.appColors` |
| `lib/core/theme/app_theme.dart` | `AppTheme.dark()`(기본), `AppTheme.light()`. 설정의 화면 테마가 바로 바꿈 |

다크: 바탕 `#101113`, 글자 `#F2F2F3`, 보조 `#B9BABF`, 선 `#2F3034`, 면 `#26272A`. 라이트: 바탕 `#FFFFFF`, 글자 `#171A20`, 보조 `#5C5E62`, 선 `#DFE0E3`, 면 `#EDEEF0`. 강조는 파랑 하나뿐입니다.

## 화면 틀

- **머리줄 화면** (`GmHeaderScreen`): 왼쪽 위 뒤로 가기(56), 제목 46/600, 오른쪽에 동작. 내용은 136에서 시작합니다. 장소·투어 선택, 학교 개요, 설정, 지역, 음성 설정.
- **좌우 나뉜 화면** (`GmSideLayout` + `GmPanel`): 왼쪽 패널 533(여백 48)에 제목·부제, 오른쪽 사진 747x688, 아래 줄 88 높이(바닥에서 12, 버튼 사이 12)에 버튼. 장소·투어 확인, 이동 중, 도착, 투어 진행·끝, PIN.
- 제목은 글자 수에 따라 88/72/60/48로 줄고 단어 단위로 줄바꿈합니다(`GmKeepAllText`).
- 누르는 요소는 최소 48dp, 방문객 화면의 큰 버튼은 88dp입니다.

## 공통 위젯

`lib/core/widgets/`, `lib/core/design_system.dart`에서 한 번에 import 합니다.

| 위젯 | 용도 |
| --- | --- |
| `GmScreen`, `GmHeaderScreen` | 화면 바탕과 머리줄 화면 |
| `GmSideLayout`, `GmPanel`, `GmStatusLabel` | 좌우 나뉜 화면, 왼쪽 패널, 점+글 상태 표시 |
| `GmBackButton` | 뒤로 가기. 화살표가 화면 여백 선에 맞음 |
| `GmButton` | primary·secondary·outline·danger, large(88)·medium(72)·small(48) |
| `GmSegmented` | 이동 속도·화면 테마처럼 칸 중 하나 고르기 |
| `GmPlaceCard` | 장소 카드(사진 236, 이름, 지역) |
| `GmDescriptionOverlay` | 사진 아래에 얹는 설명. 장소 확인과 투어 확인이 같이 씀 (펼침/접기) |
| `GmSearchField`, `GmPhoto`, `GmEmptyState`, `showGmConfirmDialog`, `GmKeepAllText` | 검색 칸, 사진(없으면 빈 면), 빈 목록 안내, 한 번 더 묻는 창, 단어 단위 줄바꿈 |

새 공통 위젯은 `gm_` 접두사로 만들고 `design_system.dart`에서 export 합니다. 한 기능에서만 쓰는 위젯은 그 기능의 `presentation/widgets/`에 둡니다.

## 화면

경로는 `lib/app/routes.dart`에 있습니다.

| 화면 | 구성 |
| --- | --- |
| 홈 (`/`) | 왼쪽에 인사말(3초 길게 누르면 관리 모드)과 시계(누르면 초·날짜까지 크게), 오른쪽에 학교 개요 / 길 찾기(큰 줄) / 학교 투어 |
| 장소 선택 (`/places`) | 제목 + 검색 칸, 사진 카드 3열. 설정에서 고른 지역의 장소만 |
| 장소 확인 (`/places/:key`) | 왼쪽에 장소 이름과 "이곳으로 안내할까요?", 오른쪽 사진 + 설명, [다른 곳 고르기] : [안내 시작] = 3:7 |
| 이동 중 (`/guide/:key`) | 왼쪽에 "이동 중", "OO로 안내하고 있어요", [안내 완료] [안내 중지], 오른쪽 사진 |
| 도착 (`/arrival/:key`) | 왼쪽에 장소 이름과 "도착했어요", 오른쪽 사진, [마침]. 뒤로 가기는 장소 선택 |
| 학교 개요 (`/school`) | 사진 띠 + 학교 이름·소개, 세 학과, 이렇게 배워요, 더 알아보기(QR 4칸) |
| 투어 선택 (`/tours`) | 옆으로 넘기는 큰 사진 카드(다음 카드가 조금 보임), 이름과 장소 수, 점 표시 |
| 투어 확인 (`/tours/:key`) | 장소 확인과 같은 구성. [장소 N곳]을 누르면 순서대로 목록이 펼쳐짐, [다른 코스] : [투어 시작] |
| 투어 진행·끝 | 왼쪽에 코스 이름, 오른쪽 사진(진행에는 "N / M 단계" 막대), 아래 버튼 |
| 관리 모드 PIN (`/admin`) | 왼쪽에 안내, 오른쪽에 4칸 점과 숫자 키패드 |
| 설정 (`/admin/home`) | 지역, 이동 속도, 음성 설정, 화면 테마, PIN 변경, 앱 종료 (아래에 확인용 항목) |
| 지역 (`/admin/region`) | 전체 + 센터 태그에서 찾은 지역을 라디오 줄로 고름 |
| 음성 설정 (`/admin/tts`) | 목소리·속도·높낮이·음량·기다리는 시간, 오른쪽에 미리 듣기 |
