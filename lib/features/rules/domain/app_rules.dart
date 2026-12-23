import 'package:equatable/equatable.dart';

import 'app_defaults.dart';
import 'tag_rules.dart';
import 'voice_rules.dart';

/// 규칙 저장소(G-Mate-Documents)의 YAML 세 파일에서 읽은 규칙 모음.
///
/// 값의 정본은 규칙 저장소이고, 앱은 켜질 때 받은 것(없으면 저장본, 그것도 없으면
/// 앱에 넣은 기본 사본)을 [current]로 둔다. 앱이 켜진 뒤 새로 받은 규칙은 그 뒤에
/// 열리는 화면부터 쓰인다.
class AppRules extends Equatable {
  const AppRules({
    required this.voice,
    required this.tags,
    required this.defaults,
  });

  final VoiceRules voice;
  final TagRules tags;
  final AppDefaults defaults;

  static AppRules? _current;

  /// 지금 쓰는 규칙. 앱 시작 때 [use]로 정해 둔다.
  static AppRules get current {
    final rules = _current;
    if (rules == null) {
      throw StateError('규칙이 아직 불러와지지 않았습니다. AppRules.use로 먼저 정하세요.');
    }
    return rules;
  }

  /// [rules]를 지금 쓰는 규칙으로 정한다.
  static void use(AppRules rules) => _current = rules;

  @override
  List<Object?> get props => [voice, tags, defaults];
}
