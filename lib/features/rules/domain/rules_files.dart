import 'package:equatable/equatable.dart';

/// 규칙 저장소의 YAML 파일 한 가지. 목록에 보이는 순서대로다.
enum RulesFileKind {
  voice('음성 안내와 명령', 'voice-commands.yaml'),
  defaults('설정 기본값', 'app-defaults.yaml'),
  tags('태그 규칙', 'tag-rules.yaml');

  const RulesFileKind(this.title, this.fileName);

  /// 화면에 보이는 이름.
  final String title;

  /// 규칙 저장소의 파일 이름.
  final String fileName;
}

/// 읽지 않은 YAML 글 세 개.
class RulesFiles extends Equatable {
  const RulesFiles({
    required this.voiceCommands,
    required this.tagRules,
    required this.appDefaults,
  });

  final String voiceCommands;
  final String tagRules;
  final String appDefaults;

  /// [kind] 파일의 글.
  String textOf(RulesFileKind kind) => switch (kind) {
    RulesFileKind.voice => voiceCommands,
    RulesFileKind.tags => tagRules,
    RulesFileKind.defaults => appDefaults,
  };

  /// [kind] 파일만 [text]로 바꾼 새 묶음.
  RulesFiles withText(RulesFileKind kind, String text) => RulesFiles(
    voiceCommands: kind == RulesFileKind.voice ? text : voiceCommands,
    tagRules: kind == RulesFileKind.tags ? text : tagRules,
    appDefaults: kind == RulesFileKind.defaults ? text : appDefaults,
  );

  /// 파일 종류 → 글.
  static RulesFiles fromTexts(Map<RulesFileKind, String> texts) => RulesFiles(
    voiceCommands: texts[RulesFileKind.voice]!,
    tagRules: texts[RulesFileKind.tags]!,
    appDefaults: texts[RulesFileKind.defaults]!,
  );

  @override
  List<Object?> get props => [voiceCommands, tagRules, appDefaults];
}
