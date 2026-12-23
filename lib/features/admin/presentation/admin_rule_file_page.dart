import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system.dart';
import '../../rules/domain/rules_files.dart';
import '../../rules/domain/rules_status.dart';
import 'bloc/admin_rules_cubit.dart';
import 'bloc/admin_rules_state.dart';
import 'widgets/rules_widgets.dart';

/// 관리 모드 - 규칙 파일 내용 보기. 지금 쓰는 파일의 원문을 읽기 전용으로 보여 주고,
/// 오른쪽 위 [받기]로 이 파일만 새로 받는다.
class AdminRuleFilePage extends StatefulWidget {
  const AdminRuleFilePage({super.key, required this.kind});

  final RulesFileKind kind;

  @override
  State<AdminRuleFilePage> createState() => _AdminRuleFilePageState();
}

class _AdminRuleFilePageState extends State<AdminRuleFilePage> {
  static const _statusTop = 108.0;
  static const _bodyTop = 172.0;
  static const _bottom = 48.0;
  static const _receiveWidth = 180.0;

  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AdminRulesCubit>();
    final semantic = context.appColors;
    final text = context.textStyles;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return BlocBuilder<AdminRulesCubit, AdminRulesState>(
      builder: (context, state) {
        final snapshot = state.snapshot;
        final body = state.texts[widget.kind];
        final busy = state.isBusyFile(widget.kind);
        return GmScreen(
          child: Stack(
            children: [
              Positioned(
                left: AppSpacing.screenHorizontal,
                right: AppSpacing.screenHorizontal,
                top: GmHeaderScreen.headerTop,
                height: GmHeaderScreen.headerHeight,
                child: Row(
                  children: [
                    GmBackButton(onPressed: () => context.pop()),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: Text(
                              widget.kind.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.headlineLarge,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            widget.kind.fileName,
                            maxLines: 1,
                            style: text.bodyMedium?.copyWith(
                              fontSize: 24,
                              color: semantic.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    RulesReceiveButton(
                      width: _receiveWidth,
                      primary: true,
                      busy: busy,
                      enabled: snapshot != null && !state.isBusy,
                      label:
                          snapshot?.info(widget.kind).notice ==
                              RulesNotice.failed
                          ? '다시 받기'
                          : '받기',
                      onPressed: () => cubit.refreshFile(widget.kind),
                    ),
                  ],
                ),
              ),
              if (snapshot != null)
                Positioned(
                  left:
                      AppSpacing.screenHorizontal +
                      GmBackButton.size -
                      14 +
                      AppSpacing.sm,
                  right: AppSpacing.screenHorizontal,
                  top: _statusTop,
                  child: RulesStatusLine(
                    info: snapshot.info(widget.kind),
                    busy: busy,
                  ),
                ),
              Positioned(
                left: AppSpacing.screenHorizontal,
                right: AppSpacing.screenHorizontal,
                top: _bodyTop,
                bottom: _bottom,
                child: Container(
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF1D1E21) : semantic.fill,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.lg,
                    horizontal: AppSpacing.xl,
                  ),
                  child: body == null
                      ? const SizedBox.shrink()
                      : ScrollbarTheme(
                          data: ScrollbarThemeData(
                            thickness: const WidgetStatePropertyAll(16),
                            thumbColor: WidgetStatePropertyAll(
                              semantic.textDisabled,
                            ),
                            radius: const Radius.circular(8),
                            thumbVisibility: const WidgetStatePropertyAll(true),
                          ),
                          child: Scrollbar(
                            controller: _scroll,
                            child: SingleChildScrollView(
                              controller: _scroll,
                              padding: const EdgeInsets.only(
                                right: AppSpacing.lg,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: Text.rich(
                                  yamlSpan(
                                    body,
                                    base: text.bodyMedium!.copyWith(
                                      fontSize: 24,
                                      height: 38 / 24,
                                    ),
                                    comment: semantic.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// YAML 원문을 줄마다 나눠 주석(`#`부터 줄 끝까지)만 [comment] 색으로 칠한다.
/// 따옴표 안의 `#`은 주석이 아니다. 들여쓰기는 그대로 둔다.
TextSpan yamlSpan(
  String source, {
  required TextStyle base,
  required Color comment,
}) {
  final spans = <InlineSpan>[];
  final lines = source.replaceAll('\r\n', '\n').split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final cut = _commentStart(line);
    final newline = i == lines.length - 1 ? '' : '\n';
    if (cut < 0) {
      spans.add(TextSpan(text: '$line$newline'));
    } else {
      if (cut > 0) spans.add(TextSpan(text: line.substring(0, cut)));
      spans.add(
        TextSpan(
          text: '${line.substring(cut)}$newline',
          style: TextStyle(color: comment),
        ),
      );
    }
  }
  return TextSpan(style: base, children: spans);
}

/// [line]에서 주석이 시작하는 위치. 없으면 -1.
int _commentStart(String line) {
  String? quote;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (quote != null) {
      if (c == quote) quote = null;
    } else if (c == '"' || c == "'") {
      quote = c;
    } else if (c == '#' &&
        (i == 0 || line[i - 1] == ' ' || line[i - 1] == '\t')) {
      return i;
    }
  }
  return -1;
}
