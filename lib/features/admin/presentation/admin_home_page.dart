import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import 'bloc/admin_home_cubit.dart';

/// 관리 모드 메인. 설정 앱처럼 묶음별 항목 목록을 두고, 누르면 세부 화면으로 간다.
class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  /// 화면 이동 대신 정보 창을 여는 항목의 route 값.
  static const _mapInfo = 'map-info';

  /// 묶음 이름과 그 안의 항목.
  static const groups = [
    (
      title: '로봇',
      items: [
        (
          icon: Icons.record_voice_over_outlined,
          title: '음성 설정',
          description: '목소리, 말하기 속도, 높낮이, 음량',
          route: AppRoutes.adminTts,
        ),
      ],
    ),
    (
      title: '진단',
      items: [
        (
          icon: Icons.map_outlined,
          title: '지도·층 정보',
          description: 'temi가 알려 주는 지도, 층, 위치(zone 포함 여부 확인용)',
          route: _mapInfo,
        ),
      ],
    ),
    (
      title: '보안',
      items: [
        (
          icon: Icons.password_rounded,
          title: 'PIN 변경',
          description: '관리 모드에 들어가는 PIN',
          route: AppRoutes.adminPinChange,
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) =>
      GmDenseTheme(child: Builder(builder: _build));

  Widget _build(BuildContext context) {
    return GmScaffold(
      eyebrow: '관리 모드',
      title: '설정',
      onBack: () => context.go(AppRoutes.home),
      body: ListView(
        children: [
          for (final (i, group) in groups.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.lg),
            _GroupLabel(group.title),
            const SizedBox(height: AppSpacing.xs),
            Material(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (j, item) in group.items.indexed) ...[
                    if (j > 0)
                      const Divider(
                        indent: AppSpacing.lg,
                        endIndent: AppSpacing.lg,
                      ),
                    _SettingRow(
                      icon: item.icon,
                      title: item.title,
                      description: item.description,
                      onTap: () => item.route == _mapInfo
                          ? _showMapInfo(context)
                          : context.push(item.route),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const _GroupLabel('앱'),
          const SizedBox(height: AppSpacing.xs),
          Material(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _SettingRow(
                  icon: Icons.power_settings_new_rounded,
                  title: '앱 종료',
                  description: 'G-Mate를 닫고 temi 홈 화면으로 나가기',
                  onTap: () => _exit(context),
                ),
                const Divider(indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                _SettingRow(
                  icon: Icons.home_outlined,
                  title: '종료하고 홈 화면 되돌리기',
                  description: '앱이 계속 다시 켜질 때, temi 홈 화면 지정을 기본으로 바꾸고 나가기',
                  onTap: () => _exit(context, resetHome: true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMapInfo(BuildContext context) async {
    final cubit = context.read<AdminHomeCubit>();
    final text = cubit.describeMaps();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('지도·층 정보'),
        content: SizedBox(
          width: 640,
          child: FutureBuilder<String>(
            future: text,
            builder: (context, snapshot) => snapshot.hasData
                ? SingleChildScrollView(child: SelectableText(snapshot.data!))
                : const Center(
                    heightFactor: 2,
                    child: CircularProgressIndicator(),
                  ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }

  Future<void> _exit(BuildContext context, {bool resetHome = false}) async {
    final cubit = context.read<AdminHomeCubit>();
    final ok = await showGmConfirmDialog(
      context,
      title: 'G-Mate를 종료할까요?',
      message: resetHome
          ? '안내가 멈추고, temi 홈 화면 지정이 기본으로 돌아가 G-Mate가 더 이상 홈에서 열리지 않습니다.'
          : '안내가 멈추고 temi 홈 화면으로 나갑니다.',
      confirmLabel: '종료',
      cancelLabel: '취소',
    );
    if (ok) await cubit.exitApp(resetHome: resetHome);
  }
}

/// 묶음 이름. 목록 카드 위에 작게 둔다.
class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.lg),
    child: Text(
      text,
      style: context.textStyles.labelSmall?.copyWith(
        color: context.appColors.textSecondary,
      ),
    ),
  );
}

/// 설정 한 줄: 아이콘 칸, 이름·설명, 오른쪽 화살표.
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  static const _iconBox = 48.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final semantic = context.appColors;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: _iconBox,
              height: _iconBox,
              decoration: BoxDecoration(
                color: colors.primary.withValues(
                  alpha: GmIcon.defaultFillOpacity,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(icon, size: AppSize.iconSm, color: colors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  Text(
                    description,
                    style: text.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSize.iconMd,
              color: semantic.textDisabled,
            ),
          ],
        ),
      ),
    );
  }
}
