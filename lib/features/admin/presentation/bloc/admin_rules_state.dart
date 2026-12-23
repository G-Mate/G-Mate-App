import 'package:equatable/equatable.dart';

import '../../../rules/domain/rules_files.dart';
import '../../../rules/domain/rules_status.dart';

class AdminRulesState extends Equatable {
  const AdminRulesState({
    this.snapshot,
    this.busy = const {},
    this.texts = const {},
  });

  /// 파일마다의 출처·받은 시각·마지막으로 한 일. 불러오기 전에는 null.
  final RulesSnapshot? snapshot;

  /// 지금 받는 중인 파일.
  final Set<RulesFileKind> busy;

  /// 내용 보기에서 읽은 파일 원문.
  final Map<RulesFileKind, String> texts;

  bool get isBusy => busy.isNotEmpty;
  bool isBusyFile(RulesFileKind kind) => busy.contains(kind);

  AdminRulesState copyWith({
    RulesSnapshot? snapshot,
    Set<RulesFileKind>? busy,
    Map<RulesFileKind, String>? texts,
  }) => AdminRulesState(
    snapshot: snapshot ?? this.snapshot,
    busy: busy ?? this.busy,
    texts: texts ?? this.texts,
  );

  @override
  List<Object?> get props => [snapshot, busy, texts];
}
