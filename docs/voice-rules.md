# 음성 듣기·거르기: 앱 쪽 구현

듣고 거르는 **규칙과 설정 키의 설명은 규칙 저장소 문서**가 정본입니다:
[G-Mate-Documents `docs/voice-rules.md`](https://github.com/G-Mate/G-Mate-Documents/blob/main/docs/voice-rules.md).
이 문서는 앱이 코드에서 정하는 부분만 적습니다.

## temi가 하고 앱은 받지 않는 것

마이크 입력, 오디오 frame, 말이 끝났는지 판단, 듣는 시간 제한, 음성 인식은 temi가 합니다.
앱은 인식이 끝난 문장 하나(`Robot.AsrListener.onAsrResult`)만 받습니다. 인식 신뢰도는 받지 않습니다.

## 어디서 무엇을 하는가

| 일 | 코드 |
| --- | --- |
| 화면 대본(intro·hint·명령)을 읽어 `VoiceScript`로 만듦 | `VoiceScripts`(`speech/presentation/voice_scripts.dart`) |
| 읽기 → 대기 → 안내 → 듣기 흐름, 누르면/덮이면 멈춤, 재질문·횟수 | `VoiceGuideCubit` |
| 정규화(`normalizeSpeech`), 포함 일치, 가장 긴 문구 우선, 최소 문구 길이 | `VoiceScript.match`(`speech/domain/voice_script.dart`) |
| 묻지 않은 말 무시(`acceptUnpromptedSpeech`), 수행 전 보여 주는 시간, 읽기 최대 대기 | `VoiceGuideCubit` |
| 설정 파일 읽기와 범위 검사 | `RulesParser`(`defaults.voice` → `VoiceListening`) |

## 앱이 코드에서 정하는 것

- **명령 id:** `VoiceScripts.knownCommands`에 있는 이름만 동작합니다. 새 id는 앱을 먼저 고쳐야 하고, 규칙 파일의 모르는 id는 무시합니다. 장소·코스 이름 명령은 접두어 `place:`·`tour:`로 센터 시퀀스에서 만듭니다.
- **정규화:** 소문자로 바꾸고 공백과 `. , ! ? ~ ·`를 지웁니다.
- **일치:** 들린 말에 문구가 들어 있으면 일치(포함 일치). 정규화한 문구가 `minPhraseLength`보다 짧으면 들린 말 전체가 그 문구여야 일치합니다. 여러 개가 맞으면 가장 긴 문구가 이깁니다.
- **못 알아들었을 때 문구:** "잘 알아듣지 못했어요."는 `VoiceGuideCubit.notUnderstood`에 있고 파일로 옮기지 않았습니다.

## 설정 키가 없을 때의 기본값

`defaults.voice`의 키가 없으면 `VoiceListening`의 코드 기본값으로 동작합니다. 키가 있으면 `{ default, min, max }`를 검사하고(`min ≤ default ≤ max`), 어긋나면 그 파일을 거절해 저장본이나 기본 사본으로 동작합니다. 앱에 넣은 기본 사본(`assets/rules/app-defaults.yaml`)은 규칙 저장소와 같은 값입니다.

| 키 | 코드 기본값 |
| --- | --- |
| `hintRepeats` | 2 (화면의 `hintRepeats`가 우선) |
| `commandDelayMs` | 1200 |
| `speakTimeoutSeconds` | 30 |
| `minPhraseLength` | 3 |
| `acceptUnpromptedSpeech` | true |
