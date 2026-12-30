import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system.dart';
import '../../place/domain/region.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/presentation/bloc/app_settings_cubit.dart';
import '../../settings/presentation/bloc/region_list_cubit.dart';

/// 관리 모드 - 지역. temi가 안내할 지역 하나를 라디오 줄로 고른다.
/// 센터의 시퀀스 태그에서 찾은 지역만 보이고, 맨 위에 '전체'가 있다.
class AdminRegionPage extends StatelessWidget {
  const AdminRegionPage({super.key});

  static const _rowHeight = 92.0;

  @override
  Widget build(BuildContext context) {
    return GmHeaderScreen(
      title: '지역',
      onBack: context.pop,
      child: BlocBuilder<RegionListCubit, RegionListState>(
        builder: (context, list) => BlocBuilder<AppSettingsCubit, AppSettings>(
          builder: (context, settings) {
            final cubit = context.read<AppSettingsCubit>();
            final semantic = context.appColors;
            final rows = [
              (
                name: Regions.all,
                summary: '모든 지역의 장소와 투어',
                selected: settings.region == null,
                value: null as String?,
              ),
              for (final r in list.regions)
                (
                  name: r.name,
                  summary: r.summary,
                  selected: settings.region == r.name,
                  value: r.name as String?,
                ),
            ];
            return ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.panelPadding),
              children: [
                Text(
                  '이 temi가 안내할 지역을 고르세요. 고른 지역의 장소와 투어만 화면에 나와요.',
                  style: context.textStyles.bodyMedium?.copyWith(
                    fontSize: 26,
                    color: semantic.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                Semantics(
                  container: true,
                  label: '지역',
                  child: Column(
                    children: [
                      for (final row in rows)
                        _RegionRow(
                          name: row.name,
                          summary: row.summary,
                          selected: row.selected,
                          onTap: () => cubit.selectRegion(row.value),
                        ),
                      Container(height: 1, color: semantic.line),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RegionRow extends StatelessWidget {
  const _RegionRow({
    required this.name,
    required this.summary,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String summary;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: '$name, $summary',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: AdminRegionPage._rowHeight,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: semantic.line)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 200,
                child: Text(
                  name,
                  style: text.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  summary,
                  style: text.bodyMedium?.copyWith(
                    fontSize: 26,
                    color: semantic.textSecondary,
                  ),
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.primary : null,
                  border: selected
                      ? null
                      : Border.all(color: semantic.textDisabled, width: 2),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 26,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
