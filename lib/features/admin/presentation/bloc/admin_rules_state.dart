import 'package:equatable/equatable.dart';

import '../../../rules/domain/rules_status.dart';

/// 규칙 파일 화면에서 마지막으로 한 일의 결과.
enum RulesNotice {
  /// 새 규칙을 받아 저장했다.
  saved,

  /// 받지 못했거나 규칙이 깨졌다. [AdminRulesState.failure]에 이유가 있다.
  failed,

  /// 저장본을 지우고 앱 기본 사본으로 되돌렸다.
  reset,
}

class AdminRulesState extends Equatable {
  const AdminRulesState({
    this.status,
    this.busy = false,
    this.notice,
    this.failure,
  });

  /// 지금 쓰는 규칙의 출처. 불러오기 전에는 null.
  final RulesStatus? status;

  /// 받거나 되돌리는 중.
  final bool busy;
  final RulesNotice? notice;
  final RulesFailure? failure;

  AdminRulesState copyWith({
    RulesStatus? status,
    bool? busy,
    RulesNotice? notice,
    RulesFailure? failure,
    bool clearNotice = false,
  }) => AdminRulesState(
    status: status ?? this.status,
    busy: busy ?? this.busy,
    notice: clearNotice ? null : (notice ?? this.notice),
    failure: clearNotice ? null : (failure ?? this.failure),
  );

  @override
  List<Object?> get props => [status, busy, notice, failure];
}
