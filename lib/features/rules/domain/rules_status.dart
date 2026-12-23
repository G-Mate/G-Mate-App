import 'package:equatable/equatable.dart';

import 'app_rules.dart';

/// 지금 쓰는 규칙이 어디서 왔는지.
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
  network('네트워크에 연결하지 못했어요'),

  /// 제한 시간 안에 받지 못했다.
  timeout('시간이 너무 오래 걸려 받지 못했어요'),

  /// 받았지만 규칙 구조가 맞지 않다. 저장하지 않았다.
  format('받은 규칙의 구조가 맞지 않아요');

  const RulesFailure(this.message);

  final String message;
}

/// 지금 쓰는 규칙의 출처와 받는 주소.
class RulesStatus extends Equatable {
  const RulesStatus({
    required this.source,
    required this.baseUrl,
    this.fetchedAt,
  });

  final RulesSource source;

  /// 마지막으로 받은 시각. 기본 사본이면 null.
  final DateTime? fetchedAt;

  /// 규칙 파일을 받는 주소.
  final String baseUrl;

  @override
  List<Object?> get props => [source, fetchedAt, baseUrl];
}

/// 규칙 받기 결과. 성공이면 [rules]가 있고, 실패면 [failure]가 있다.
class RulesRefreshResult extends Equatable {
  const RulesRefreshResult.success(AppRules this.rules) : failure = null;
  const RulesRefreshResult.failed(RulesFailure this.failure) : rules = null;

  final AppRules? rules;
  final RulesFailure? failure;

  bool get isSuccess => rules != null;

  @override
  List<Object?> get props => [rules, failure];
}
