import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system.dart';
import '../../rules/domain/rules_status.dart';
import 'bloc/admin_rules_cubit.dart';
import 'bloc/admin_rules_state.dart';

/// 관리 모드 - 규칙 파일. 지금 쓰는 규칙의 출처와 받는 주소를 보여 주고,
/// 규칙 저장소에서 직접 받거나 앱 기본 규칙으로 되돌린다.
///
/// 위에서부터 정보 세 줄, 결과 상자, 화면 아래 버튼 한 줄(왼쪽 3 : 오른쪽 7)이다.
class AdminRulesPage extends StatelessWidget {
  const AdminRulesPage({super.key});

  static const _rowHeight = 96.0;
  static const _labelWidth = 320.0;
  static const _bottomMargin = 48.0;
  static const _buttonGap = 12.0;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AdminRulesCubit>();
    return GmHeaderScreen(
      title: '규칙 파일',
      onBack: () => context.pop(),
      child: BlocBuilder<AdminRulesCubit, AdminRulesState>(
        builder: (context, state) {
          final status = state.status;
          final canReset =
              !state.busy &&
              status != null &&
              status.source != RulesSource.assets;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _InfoRow(
                label: '지금 쓰는 규칙',
                value: status?.source.label ?? '',
                valueSize: 30,
              ),
              _InfoRow(
                label: '마지막으로 받은 시각',
                value: status == null ? '' : fetchedAtLabel(status.fetchedAt),
                valueSize: 30,
              ),
              _InfoRow(
                label: '받는 주소',
                value: status == null ? '' : addressLabel(status.baseUrl),
                valueSize: 26,
              ),
              const SizedBox(height: AppSpacing.xl),
              _ResultBox(state: state),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Opacity(
                      opacity: canReset ? 1 : 0.4,
                      child: GmButton(
                        label: '기본 규칙으로 되돌리기',
                        size: GmButtonSize.large,
                        variant: GmButtonVariant.secondary,
                        expanded: true,
                        onPressed: canReset
                            ? () => _confirmReset(context)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: _buttonGap),
                  Expanded(
                    flex: 7,
                    child: GmButton(
                      label: state.busy
                          ? '받는 중'
                          : state.notice == RulesNotice.failed
                          ? '다시 받기'
                          : '지금 받기',
                      size: GmButtonSize.large,
                      expanded: true,
                      onPressed: state.busy ? null : cubit.refresh,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: _bottomMargin),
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
      title: '기본 규칙으로 되돌릴까요?',
      message: '받아서 저장해 둔 규칙을 지우고, 앱에 들어 있는 기본 규칙을 써요. 나중에 다시 받을 수 있어요.',
      confirmLabel: '되돌리기',
      cancelLabel: '취소',
      confirmVariant: GmButtonVariant.primary,
    );
    if (ok) await cubit.resetToAssets();
  }

  /// `2026년 12월 23일 10:57` 모양의 기기 시각. 받은 적이 없으면 `받은 적 없음`.
  static String fetchedAtLabel(DateTime? at) {
    if (at == null) return '받은 적 없음';
    final t = at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}년 ${t.month}월 ${t.day}일 ${two(t.hour)}:${two(t.minute)}';
  }

  /// 주소에서 `https://`를 뺀 글.
  static String addressLabel(String baseUrl) =>
      baseUrl.replaceFirst(RegExp(r'^https?://'), '');
}

/// 정보 한 줄(96): 위에 가는 선, 왼쪽에 라벨(26, 보조색), 오른쪽에 값(굵게).
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    required this.valueSize,
  });

  final String label;
  final String value;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    return Container(
      height: AdminRulesPage._rowHeight,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: semantic.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: AdminRulesPage._labelWidth,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyLarge?.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w400,
                color: semantic.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyLarge?.copyWith(
                fontSize: valueSize,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 결과 상자(높이 128): 왼쪽에 상태 아이콘 48, 오른쪽에 큰 글과 보조 글.
/// 빨강은 아이콘에만 쓰고 글자는 본문색이다.
class _ResultBox extends StatelessWidget {
  const _ResultBox({required this.state});

  final AdminRulesState state;

  static const _height = 128.0;
  static const _success = Color(0xFF1E8A50);

  static const _applyLater = '다음에 여는 화면부터 적용돼요';

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    final (String title, String detail) = _message();
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        height: _height,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        decoration: BoxDecoration(
          color: semantic.fill,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            _icon(context),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge?.copyWith(
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      fontSize: 24,
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, String) _message() {
    if (state.busy) return ('규칙을 받고 있어요', '잠시만 기다려 주세요');
    return switch (state.notice) {
      null => ('버튼을 누르면 새 규칙을 받아 와요', '새 규칙은 다음에 여는 화면부터 적용돼요'),
      RulesNotice.saved => ('새 규칙을 받아 저장했어요', _applyLater),
      RulesNotice.reset => ('기본 규칙으로 되돌렸어요', _applyLater),
      RulesNotice.failed => switch (state.failure) {
        RulesFailure.timeout => (
          '시간이 오래 걸려서 멈췄어요',
          '지금 쓰는 규칙은 그대로예요. 잠시 뒤 다시 받아 주세요',
        ),
        RulesFailure.format => (
          '받은 규칙 파일에 잘못된 곳이 있어요',
          '지금 쓰는 규칙은 그대로예요. 규칙 저장소의 파일을 확인해 주세요',
        ),
        _ => ('인터넷에 연결하지 못했어요', '지금 쓰는 규칙은 그대로예요. 와이파이를 확인하고 다시 받아 주세요'),
      },
    };
  }

  Widget _icon(BuildContext context) {
    const size = 48.0;
    if (state.busy) {
      return const SizedBox.square(
        dimension: size,
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xxs),
          child: CircularProgressIndicator(strokeWidth: 5),
        ),
      );
    }
    Widget disc(Color color, IconData icon) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, size: 32, color: Colors.white),
    );
    return switch (state.notice) {
      RulesNotice.saved ||
      RulesNotice.reset => disc(_success, Icons.check_rounded),
      RulesNotice.failed => disc(AppColors.danger, Icons.priority_high_rounded),
      null => Icon(
        Icons.cloud_download_rounded,
        size: size,
        color: context.appColors.textSecondary,
      ),
    };
  }
}
