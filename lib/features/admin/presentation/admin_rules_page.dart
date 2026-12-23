import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system.dart';
import 'bloc/admin_rules_cubit.dart';
import 'bloc/admin_rules_state.dart';

/// 관리 모드 - 규칙 파일. 지금 쓰는 규칙의 출처와 받는 주소를 보여 주고,
/// 규칙 저장소에서 직접 받거나 앱 기본 사본으로 되돌린다.
class AdminRulesPage extends StatelessWidget {
  const AdminRulesPage({super.key});

  static const _labelWidth = 200.0;
  static const _contentWidth = 880.0;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AdminRulesCubit>();
    return GmHeaderScreen(
      title: '규칙 파일',
      onBack: () => context.pop(),
      child: BlocBuilder<AdminRulesCubit, AdminRulesState>(
        builder: (context, state) {
          final status = state.status;
          return ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.panelPadding),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _contentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoRow(
                        label: '지금 쓰는 규칙',
                        value: status?.source.label ?? '확인하는 중',
                      ),
                      _InfoRow(
                        label: '마지막으로 받은 시각',
                        value: status == null
                            ? ''
                            : _fetchedAtLabel(status.fetchedAt),
                      ),
                      _InfoRow(label: '받는 주소', value: status?.baseUrl ?? ''),
                      const SizedBox(height: 32),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          SizedBox(
                            width: 240,
                            child: GmButton(
                              label: '지금 받기',
                              icon: Icons.cloud_download_rounded,
                              size: GmButtonSize.small,
                              expanded: true,
                              loading: state.busy,
                              onPressed: state.busy ? null : cubit.refresh,
                            ),
                          ),
                          SizedBox(
                            width: 320,
                            child: GmButton(
                              label: '기본 사본으로 되돌리기',
                              size: GmButtonSize.small,
                              variant: GmButtonVariant.outline,
                              expanded: true,
                              onPressed: state.busy
                                  ? null
                                  : () => _confirmReset(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _Notice(state: state),
                      const SizedBox(height: 8),
                      Text(
                        '새 규칙은 그 뒤에 열리는 화면부터 쓰여요.',
                        style: context.textStyles.bodyMedium?.copyWith(
                          color: context.appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final cubit = context.read<AdminRulesCubit>();
    final ok = await showGmConfirmDialog(
      context,
      title: '기본 사본으로 되돌릴까요?',
      message: '저장해 둔 규칙을 지우고 앱에 들어 있는 기본 사본을 씁니다. 다시 받으면 새 규칙이 저장돼요.',
      confirmLabel: '되돌리기',
      cancelLabel: '취소',
    );
    if (ok) await cubit.resetToAssets();
  }

  /// `2026-12-23 10:05` 모양의 지역 시각. 받은 적이 없으면 안내 글.
  static String _fetchedAtLabel(DateTime? at) {
    if (at == null) return '받은 적 없음';
    final t = at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: semantic.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AdminRulesPage._labelWidth,
            child: Text(
              label,
              style: text.bodyMedium?.copyWith(color: semantic.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// 마지막으로 한 일의 결과 한 줄. 아직 한 일이 없으면 비어 있다.
class _Notice extends StatelessWidget {
  const _Notice({required this.state});

  final AdminRulesState state;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final message = switch (state.notice) {
      _ when state.busy => '규칙 저장소에서 받는 중이에요…',
      RulesNotice.saved => '새 규칙을 저장했어요',
      RulesNotice.failed =>
        '받지 못했어요. ${state.failure?.message ?? ''}. 지금 쓰는 규칙은 그대로예요.',
      RulesNotice.reset => '기본 사본으로 되돌렸어요',
      null => null,
    };
    if (message == null) return const SizedBox(height: 32);
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: text.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: state.notice == RulesNotice.failed
              ? context.colors.error
              : null,
        ),
      ),
    );
  }
}
