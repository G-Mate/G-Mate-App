import 'package:equatable/equatable.dart';

/// 규칙 저장소의 YAML 파일 이름.
abstract final class RulesFileNames {
  static const voiceCommands = 'voice-commands.yaml';
  static const tagRules = 'tag-rules.yaml';
  static const appDefaults = 'app-defaults.yaml';

  static const all = [voiceCommands, tagRules, appDefaults];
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

  /// 파일 이름 → 글.
  Map<String, String> toMap() => {
    RulesFileNames.voiceCommands: voiceCommands,
    RulesFileNames.tagRules: tagRules,
    RulesFileNames.appDefaults: appDefaults,
  };

  /// [map]에 세 파일이 모두 있으면 만들고, 하나라도 없으면 null.
  static RulesFiles? fromMap(Map<String, String> map) {
    final voice = map[RulesFileNames.voiceCommands];
    final tags = map[RulesFileNames.tagRules];
    final defaults = map[RulesFileNames.appDefaults];
    if (voice == null || tags == null || defaults == null) return null;
    return RulesFiles(
      voiceCommands: voice,
      tagRules: tags,
      appDefaults: defaults,
    );
  }

  @override
  List<Object?> get props => [voiceCommands, tagRules, appDefaults];
}
