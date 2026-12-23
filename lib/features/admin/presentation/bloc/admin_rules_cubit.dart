import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../rules/domain/app_rules.dart';
import '../../../rules/domain/rules_files.dart';
import '../../../rules/domain/rules_repository.dart';
import '../../../rules/domain/rules_status.dart';
import 'admin_rules_state.dart';

/// 관리 모드 - 규칙 파일. 규칙 저장소의 파일을 파일마다 받아 보고 원문을 읽는다. 새 규칙은 그 뒤에 열리는 화면부터 쓰인다.
class AdminRulesCubit extends Cubit<AdminRulesState> {
  AdminRulesCubit(this._rules) : super(const AdminRulesState());

  final RulesRepository _rules;

  /// 파일마다의 상태를 읽는다.
  Future<void> load() async {
    final snapshot = await _rules.snapshot();
    if (!isClosed) emit(state.copyWith(snapshot: snapshot));
  }

  /// [kind] 파일의 원문을 읽는다. 받으면 새로 읽는다.
  Future<void> loadText(RulesFileKind kind) async {
    final text = await _rules.textOf(kind);
    if (!isClosed) emit(state.copyWith(texts: {...state.texts, kind: text}));
  }

  Future<void> refreshFile(RulesFileKind kind) =>
      _run({kind}, () => _rules.refreshFile(kind));

  Future<void> refreshAll() =>
      _run(RulesFileKind.values.toSet(), _rules.refreshAll);

  /// 하는 중이면 아무것도 하지 않는다. 끝나면 새 규칙을 쓰고 상태를 다시 읽는다.
  Future<void> _run(
    Set<RulesFileKind> kinds,
    Future<RulesOperation> Function() action,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(busy: kinds));
    final operation = await action();
    AppRules.use(operation.rules);
    final snapshot = await _rules.snapshot();
    final texts = {
      for (final kind in state.texts.keys) kind: await _rules.textOf(kind),
    };
    if (isClosed) return;
    emit(AdminRulesState(snapshot: snapshot, texts: texts));
  }
}
