import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../../../core/robot/robot_speed.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/presentation/bloc/app_settings_cubit.dart';
import 'bloc/admin_home_cubit.dart';
import 'widgets/speed_stepper.dart';

/// 관리 모드 메인 - 설정. 줄마다 아이콘, 이름과 설명, 오른쪽에 값이나 고르는 칸을 둔다.
/// 지역·음성·PIN은 눌러서 세부 화면으로 가고, 이동 속도와 화면 테마는 바로 바꾼다.
class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  static const _rowHeight = 104.0;

  @override
  Widget build(BuildContext context) {
    return GmHeaderScreen(
      title: '설정',
      onBack: () => context.go(AppRoutes.home),
      child: BlocBuilder<AppSettingsCubit, AppSettings>(
        builder: (context, settings) {
          final cubit = context.read<AppSettingsCubit>();
          return ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.panelPadding),
            children: [
              _SettingRow(
                icon: Icons.location_on_rounded,
                title: '지역',
                description: '이 temi가 안내할 지역',
                value: settings.regionLabel,
                onTap: () => context.push(AppRoutes.adminRegion),
              ),
              _SettingRow(
                icon: Icons.speed_rounded,
                title: '이동 속도',
                description: '안내할 때 temi가 움직이는 빠르기',
                control: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SpeedStepper(
                      tenths: settings.speed,
                      onChanged: cubit.selectSpeed,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    // 숫자가 세 값과 같을 때만 그 버튼이 선택 표시된다.
                    GmSegmented<int>(
                      semanticLabel: '이동 속도 고르기',
                      options: [
                        for (final s in RobotSpeed.values) (s.label, s.tenths),
                      ],
                      value: settings.speed,
                      onChanged: cubit.selectSpeed,
                    ),
                  ],
                ),
              ),
              _SettingRow(
                icon: Icons.record_voice_over_rounded,
                title: '음성 설정',
                description: '목소리, 말하기 속도, 높낮이, 음량',
                onTap: () => context.push(AppRoutes.adminTts),
              ),
              _SettingRow(
                icon: Icons.contrast_rounded,
                title: '화면 테마',
                description: '어두운 화면과 밝은 화면 중에서 고르기',
                control: GmSegmented<ThemeChoice>(
                  semanticLabel: '화면 테마',
                  options: [for (final t in ThemeChoice.values) (t.label, t)],
                  value: settings.theme,
                  onChanged: cubit.selectTheme,
                ),
              ),
              _SettingRow(
                icon: Icons.cloud_download_rounded,
                title: '규칙 파일',
                description: '음성 명령·태그 규칙·기본값을 규칙 저장소에서 받기',
                value: '파일 3개',
                onTap: () => context.push(AppRoutes.adminRules),
              ),
              _SettingRow(
                icon: Icons.lock_rounded,
                title: 'PIN 변경',
                description: '관리 모드에 들어가는 PIN',
                onTap: () => context.push(AppRoutes.adminPinChange),
              ),
              _SettingRow(
                icon: Icons.power_settings_new_rounded,
                title: '앱 종료',
                description: 'G-Mate를 닫고 temi 홈 화면으로 나가기',
                onTap: () => _exit(context),
              ),
              _SettingRow(
                icon: Icons.home_outlined,
                title: '종료하고 홈 화면 되돌리기',
                description: '앱이 계속 다시 켜질 때, temi 홈 화면 지정을 기본으로 바꾸고 나가기',
                onTap: () => _exit(context, resetHome: true),
              ),
              _SettingRow(
                icon: Icons.map_outlined,
                title: '지도·층 정보',
                description: 'temi가 알려 주는 지도, 층, 위치 (확인용)',
                onTap: () => _showMapInfo(context),
              ),
              Container(height: 1, color: context.appColors.line),
            ],
          );
        },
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

/// 설정 한 줄(104): 아이콘, 이름·설명, 오른쪽에 값·고르는 칸·화살표. 위에 가는 선이 있다.
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.description,
    this.value,
    this.control,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;

  /// 오른쪽에 글로 보이는 현재 값(누르면 세부 화면).
  final String? value;

  /// 오른쪽에 둘 고르는 칸. 있으면 줄 전체를 누를 수는 없다.
  final Widget? control;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    final row = Container(
      height: AdminHomePage._rowHeight,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: semantic.line)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 36, color: context.colors.onSurface),
          const SizedBox(width: 28),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    color: semantic.textSecondary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          if (control != null)
            control!
          else ...[
            if (value != null) ...[
              Text(
                value!,
                style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 12),
            ],
            Icon(
              Icons.chevron_right_rounded,
              size: 32,
              color: semantic.textSecondary,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: value == null ? title : '$title, $value',
      excludeSemantics: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}
