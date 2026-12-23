import 'package:equatable/equatable.dart';

import 'app_rules.dart';
import 'rules_files.dart';

/// 지금 쓰는 규칙 파일이 어디서 왔는지.
enum RulesSource {
  /// 이번 실행에서 규칙 저장소에서 새로 받았다.
  remote('방금 받은 규칙'),

  /// 지난번에 받아 저장해 둔 것이다.
  saved('저장해 둔 규칙'),

  /// 앱에 넣어 둔 기본 사본이다.
  assets('앱 기본 규칙');

  const RulesSource(this.label);

  final String label;
}

/// 규칙 받기가 실패한 이유.
enum RulesFailure {
  /// 연결하지 못했거나 파일을 받지 못했다.
  network,

  /// 제한 시간 안에 받지 못했다.
  timeout,

  /// 받았지만 규칙 구조가 맞지 않거나 나머지 파일과 맞지 않는다. 저장하지 않았다.
  format,
}

/// 파일 하나에 마지막으로 한 일.
enum RulesNotice {
  /// 새 규칙을 받아 저장했다.
  saved,

  /// 받지 못했거나 규칙이 맞지 않다. [RuleFileInfo.failure]에 이유가 있다.
  failed,
}

/// 규칙 파일 하나의 출처, 받은 시각, 마지막으로 한 일.
class RuleFileInfo extends Equatable {
  const RuleFileInfo({
    required this.kind,
    required this.source,
    this.fetchedAt,
    this.notice,
    this.failure,
  });

  final RulesFileKind kind;
  final RulesSource source;

  /// 마지막으로 받은 시각. 앱 기본 규칙이면 null.
  final DateTime? fetchedAt;

  /// 이번 실행에서 이 파일에 마지막으로 한 일. 한 적이 없으면 null.
  final RulesNotice? notice;
  final RulesFailure? failure;

  @override
  List<Object?> get props => [kind, source, fetchedAt, notice, failure];
}

/// 규칙 파일 세 개의 상태와 받는 주소.
class RulesSnapshot extends Equatable {
  const RulesSnapshot({required this.baseUrl, required this.files});

  /// 규칙 파일을 받는 주소(마지막 `/` 없이).
  final String baseUrl;

  /// [RulesFileKind.values] 순서.
  final List<RuleFileInfo> files;

  RuleFileInfo info(RulesFileKind kind) =>
      files.firstWhere((f) => f.kind == kind);

  @override
  List<Object?> get props => [baseUrl, files];
}

/// 파일 하나의 받기 결과. [failure]가 null이면 성공이다.
class RuleFileResult extends Equatable {
  const RuleFileResult(this.kind, [this.failure]);

  final RulesFileKind kind;
  final RulesFailure? failure;

  bool get isSuccess => failure == null;

  @override
  List<Object?> get props => [kind, failure];
}

/// 받기를 마친 결과: 파일마다의 결과와, 그 뒤에 쓸 규칙.
class RulesOperation extends Equatable {
  const RulesOperation({required this.results, required this.rules});

  final List<RuleFileResult> results;
  final AppRules rules;

  bool get anySuccess => results.any((r) => r.isSuccess);

  @override
  List<Object?> get props => [results, rules];
}
