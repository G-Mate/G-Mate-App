import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../rules/domain/app_rules.dart';
import '../../../rules/domain/rules_repository.dart';
import 'admin_rules_state.dart';

/// 관리 모드 - 규칙 파일. 규칙 저장소에서 규칙을 직접 받아 보거나 기본 사본으로 되돌린다.
/// 새 규칙은 그 뒤에 열리는 화면부터 쓰인다.
class AdminRulesCubit extends Cubit<AdminRulesState> {
  AdminRulesCubit(this._rules) : super(const AdminRulesState());

  final RulesRepository _rules;

  Future<void> load() async {
    final status = await _rules.status();
    if (!isClosed) emit(state.copyWith(status: status));
  }

  /// 규칙 저장소에서 지금 받는다. 이미 받는 중이면 아무것도 하지 않는다.
  Future<void> refresh() async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearNotice: true));
    final result = await _rules.refreshNow();
    final rules = result.rules;
    if (rules != null) AppRules.use(rules);
    final status = await _rules.status();
    if (isClosed) return;
    emit(
      AdminRulesState(
        status: status,
        notice: result.isSuccess ? RulesNotice.saved : RulesNotice.failed,
        failure: result.failure,
      ),
    );
  }

  /// 저장해 둔 규칙을 지우고 앱 기본 사본으로 되돌린다.
  Future<void> resetToAssets() async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearNotice: true));
    AppRules.use(await _rules.resetToAssets());
    final status = await _rules.status();
    if (isClosed) return;
    emit(AdminRulesState(status: status, notice: RulesNotice.reset));
  }
}
