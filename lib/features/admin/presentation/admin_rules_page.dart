import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../rules/domain/rules_files.dart';
import '../../rules/domain/rules_status.dart';
import 'bloc/admin_rules_cubit.dart';
import 'bloc/admin_rules_state.dart';
import 'widgets/rules_widgets.dart';

/// 관리 모드 - 규칙 파일. 파일 세 개의 상태를 보여 주고, 파일마다 또는 모두 받는다.
/// 줄을 누르면 지금 쓰는 파일의 내용을 읽는다.
class AdminRulesPage extends StatelessWidget {
  const AdminRulesPage({super.key});

  static const _rowHeight = 120.0;
  static const _receiveWidth = 140.0;
  static const _receiveAllWidth = 180.0;
  static const _buttonGap = 28.0;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AdminRulesCubit>();
    return BlocBuilder<AdminRulesCubit, AdminRulesState>(
      builder: (context, state) {
        final snapshot = state.snapshot;
        return GmHeaderScreen(
          title: '규칙 파일',
          onBack: () => context.pop(),
          actions: [
            RulesReceiveButton(
              width: _receiveAllWidth,
              label: '모두 받기',
              primary: true,
              busy: state.busy.length == RulesFileKind.values.length,
              enabled: snapshot != null && !state.isBusy,
              onPressed: cubit.refreshAll,
            ),
          ],
          child: snapshot == null
              ? const SizedBox.shrink()
              : ListView(
                  children: [
                    for (final kind in RulesFileKind.values)
                      _FileRow(
                        info: snapshot.info(kind),
                        busy: state.isBusyFile(kind),
                        enabled: !state.isBusy,
                        onOpen: () => context.push(
                          AppRoutes.adminRuleFilePath(kind.name),
                        ),
                        onReceive: () => cubit.refreshFile(kind),
                        isLast: kind == RulesFileKind.values.last,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

/// 파일 한 줄(120): 왼쪽은 눌러서 내용을 보는 영역(이름, 상태 줄, 화살표), 오른쪽은 [받기].
class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.info,
    required this.busy,
    required this.enabled,
    required this.onOpen,
    required this.onReceive,
    required this.isLast,
  });

  final RuleFileInfo info;
  final bool busy;
  final bool enabled;
  final VoidCallback onOpen;
  final VoidCallback onReceive;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    final line = BorderSide(color: semantic.line);
    return Container(
      height: AdminRulesPage._rowHeight,
      decoration: BoxDecoration(
        border: Border(top: line, bottom: isLast ? line : BorderSide.none),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: '${info.kind.title} 내용 보기',
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(
                                child: Text(
                                  info.kind.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Text(
                                info.kind.fileName,
                                maxLines: 1,
                                style: text.bodySmall?.copyWith(
                                  fontSize: 22,
                                  color: semantic.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          RulesStatusLine(info: info, busy: busy),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 28,
                      color: semantic.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AdminRulesPage._buttonGap),
          RulesReceiveButton(
            width: AdminRulesPage._receiveWidth,
            busy: busy,
            enabled: enabled,
            label: info.notice == RulesNotice.failed ? '다시 받기' : '받기',
            onPressed: onReceive,
          ),
        ],
      ),
    );
  }
}
