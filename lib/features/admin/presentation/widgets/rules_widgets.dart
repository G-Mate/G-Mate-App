import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';
import '../../../rules/domain/rules_status.dart';

/// 규칙 파일 화면에서 같이 쓰는 글과 부품.
abstract final class RulesTexts {
  static const green = Color(0xFF1E8A50);

  /// 파일 상태 한 줄의 글.
  static String statusOf(RuleFileInfo info, {required bool busy}) {
    if (busy) return '받고 있어요';
    if (info.notice == RulesNotice.saved) {
      return '새 규칙을 받았어요. 다음 화면부터 적용돼요';
    }
    if (info.notice == RulesNotice.failed) {
      return switch (info.failure) {
        RulesFailure.timeout => '시간이 오래 걸려 멈췄어요. 쓰던 규칙은 그대로예요',
        RulesFailure.format => '파일에 잘못된 곳이 있어요. 쓰던 규칙은 그대로예요',
        _ => '인터넷에 연결하지 못했어요. 쓰던 규칙은 그대로예요',
      };
    }
    final at = info.fetchedAt;
    if (at == null) return '앱에 들어 있는 기본 규칙';
    final t = at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.month}월 ${t.day}일 ${two(t.hour)}:${two(t.minute)}에 받음';
  }
}

/// 상태 한 줄: 앞에 28dp 원형 아이콘(받는 중, 성공, 실패)과 보조색 글(24dp).
class RulesStatusLine extends StatelessWidget {
  const RulesStatusLine({super.key, required this.info, required this.busy});

  final RuleFileInfo info;
  final bool busy;

  static const _icon = 28.0;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final Widget? icon;
    if (busy) {
      icon = const Padding(
        padding: EdgeInsets.all(2),
        child: CircularProgressIndicator(strokeWidth: 3),
      );
    } else if (info.notice == RulesNotice.saved) {
      icon = _disc(RulesTexts.green, Icons.check_rounded);
    } else if (info.notice == RulesNotice.failed) {
      icon = _disc(AppColors.danger, Icons.priority_high_rounded);
    } else {
      icon = null;
    }
    return Semantics(
      liveRegion: true,
      container: true,
      child: Row(
        children: [
          if (icon != null) ...[
            SizedBox.square(dimension: _icon, child: icon),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Text(
              RulesTexts.statusOf(info, busy: busy),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.bodyMedium?.copyWith(
                fontSize: 24,
                color: semantic.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _disc(Color color, IconData icon) => DecoratedBox(
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Icon(icon, size: 20, color: Colors.white),
  );
}

/// [받기]·[모두 받기] 버튼(높이 72). 받는 중이면 글이 '받는 중'이고 반투명으로 누를 수 없다.
class RulesReceiveButton extends StatelessWidget {
  const RulesReceiveButton({
    super.key,
    required this.width,
    required this.busy,
    required this.enabled,
    required this.onPressed,
    this.label = '받기',
    this.primary = false,
  });

  final double width;

  /// 이 버튼이 맡은 파일을 받는 중.
  final bool busy;

  /// 다른 파일을 받는 중이 아니라서 누를 수 있다.
  final bool enabled;
  final VoidCallback onPressed;
  final String label;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final pressable = enabled && !busy;
    return SizedBox(
      width: width,
      child: Opacity(
        opacity: pressable ? 1 : 0.5,
        child: IgnorePointer(
          ignoring: !pressable,
          child: GmButton(
            label: busy ? '받는 중' : label,
            expanded: true,
            variant: primary
                ? GmButtonVariant.primary
                : GmButtonVariant.secondary,
            onPressed: pressable ? onPressed : () {},
          ),
        ),
      ),
    );
  }
}
