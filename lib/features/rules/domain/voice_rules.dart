import 'package:equatable/equatable.dart';

/// 화면에서 읽어 줄 말 한 줄. [when]이 있으면 그 조건일 때만 읽는다.
class VoiceLineRule extends Equatable {
  const VoiceLineRule(this.text, {this.cue, this.when});

  final String text;
  final String? cue;

  /// 읽을 조건. 지금은 `centerTour`(가운데 코스가 있을 때)만 안다.
  final String? when;

  @override
  List<Object?> get props => [text, cue, when];
}

/// 알아들을 명령 하나. [say]가 있으면 알아들었을 때 그 말을 읽는다.
class VoiceCommandRule extends Equatable {
  const VoiceCommandRule({required this.id, required this.phrases, this.say});

  final String id;
  final List<String> phrases;
  final String? say;

  @override
  List<Object?> get props => [id, phrases, say];
}

/// 센터 시퀀스(장소·코스)에서 만드는 명령. 이름마다 명령이 하나 생긴다.
class DynamicCommandRule extends Equatable {
  const DynamicCommandRule({
    required this.idPrefix,
    required this.source,
    required this.phrases,
  });

  /// 명령 id 앞부분(예: `place:`). 뒤에 시퀀스 key가 붙는다.
  final String idPrefix;

  /// `places` 또는 `tours`.
  final String source;

  /// 말. `{name}`은 장소·코스 이름.
  final List<String> phrases;

  @override
  List<Object?> get props => [idPrefix, source, phrases];
}

/// 화면 하나의 음성 안내 규칙.
class ScreenVoiceRules extends Equatable {
  const ScreenVoiceRules({
    this.intro = const [],
    this.hint,
    this.waitBeforeHintMs,
    this.hintRepeats,
    this.commands = const [],
    this.dynamicCommands = const [],
  });

  final List<VoiceLineRule> intro;
  final String? hint;
  final int? waitBeforeHintMs;

  /// 화면이 따로 정하지 않으면(null) app-defaults의 `defaults.voice.hintRepeats`를 쓴다.
  final int? hintRepeats;
  final List<VoiceCommandRule> commands;
  final List<DynamicCommandRule> dynamicCommands;

  @override
  List<Object?> get props => [
    intro,
    hint,
    waitBeforeHintMs,
    hintRepeats,
    commands,
    dynamicCommands,
  ];
}

/// 음성 안내와 음성 명령 규칙(voice-commands.yaml).
class VoiceRules extends Equatable {
  const VoiceRules(this.screens);

  /// 화면 이름(`home`, `placeSelect` …) → 그 화면의 규칙.
  final Map<String, ScreenVoiceRules> screens;

  @override
  List<Object?> get props => [screens];
}
