import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/robot/robot_controller.dart';
import '../features/admin/domain/admin_pin_repository.dart';
import '../features/admin/presentation/admin_home_page.dart';
import '../features/admin/presentation/admin_pin_change_page.dart';
import '../features/admin/presentation/admin_pin_page.dart';
import '../features/admin/presentation/admin_rule_file_page.dart';
import '../features/admin/presentation/admin_rules_page.dart';
import '../features/admin/presentation/admin_tts_page.dart';
import '../features/admin/presentation/admin_region_page.dart';
import '../features/admin/presentation/bloc/admin_home_cubit.dart';
import '../features/admin/presentation/bloc/admin_pin_change_cubit.dart';
import '../features/admin/presentation/bloc/admin_pin_cubit.dart';
import '../features/admin/presentation/bloc/admin_rules_cubit.dart';
import '../features/admin/presentation/bloc/admin_tts_cubit.dart';
import '../features/guide/presentation/arrival_page.dart';
import '../features/guide/presentation/bloc/guide_bloc.dart';
import '../features/guide/presentation/guiding_page.dart';
import '../features/home/presentation/home_page.dart';
import '../features/place/domain/place.dart';
import '../features/place/domain/place_repository.dart';
import '../features/place/presentation/bloc/place_detail_cubit.dart';
import '../features/place/presentation/bloc/place_select_cubit.dart';
import '../features/place/presentation/place_confirm_page.dart';
import '../features/place/presentation/place_select_page.dart';
import '../features/school/presentation/school_overview_page.dart';
import '../features/school/presentation/school_web_page.dart';
import '../features/rules/domain/rules_files.dart';
import '../features/rules/domain/rules_repository.dart';
import '../features/settings/domain/app_settings_repository.dart';
import '../features/settings/presentation/bloc/region_list_cubit.dart';
import '../features/speech/domain/speech_settings_repository.dart';
import '../features/speech/presentation/bloc/voice_guide_cubit.dart';
import '../features/speech/presentation/voice_scripts.dart';
import '../features/tour/domain/tour_repository.dart';
import '../features/tour/presentation/bloc/tour_bloc.dart';
import '../features/tour/presentation/bloc/tour_detail_cubit.dart';
import '../features/tour/presentation/bloc/tour_select_cubit.dart';
import '../features/tour/presentation/tour_confirm_page.dart';
import '../features/tour/presentation/tour_done_page.dart';
import '../features/tour/presentation/tour_run_page.dart';
import '../features/tour/presentation/tour_select_page.dart';
import 'di.dart';
import 'routes.dart';

export 'routes.dart';

GoRouter createRouter({String initialLocation = AppRoutes.home}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => BlocProvider(
        create: (_) => _voice()..start(VoiceScripts.home),
        child: const HomePage(),
      ),
    ),

    // 길 찾기
    GoRoute(
      path: AppRoutes.placeSelect,
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => PlaceSelectCubit(
              getIt<PlaceRepository>(),
              getIt<AppSettingsRepository>(),
            )..load(),
          ),
          BlocProvider(create: (_) => _voice()),
        ],
        child: const PlaceSelectPage(),
      ),
      routes: [
        GoRoute(
          path: ':key',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => PlaceDetailCubit(
                  getIt<PlaceRepository>(),
                  state.pathParameters['key']!,
                )..load(),
              ),
              BlocProvider(create: (_) => _voice()),
            ],
            child: const PlaceConfirmPage(),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/guide/:key',
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => GuideBloc(
              robot: getIt<RobotController>(),
              places: getIt<PlaceRepository>(),
              placeKey: state.pathParameters['key']!,
              initialPlace: state.extra is Place ? state.extra! as Place : null,
            )..add(const GuideStarted()),
          ),
          BlocProvider(create: (_) => _voice()),
        ],
        child: const GuidingPage(),
      ),
    ),
    GoRoute(
      path: '/arrival/:key',
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => PlaceDetailCubit(
              getIt<PlaceRepository>(),
              state.pathParameters['key']!,
            )..load(),
          ),
          BlocProvider(create: (_) => _voice()),
        ],
        child: const ArrivalPage(),
      ),
    ),

    // 학교 투어
    GoRoute(
      path: AppRoutes.tourSelect,
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => TourSelectCubit(
              getIt<TourRepository>(),
              getIt<AppSettingsRepository>(),
            )..load(),
          ),
          BlocProvider(create: (_) => _voice()),
        ],
        child: const TourSelectPage(),
      ),
      routes: [
        GoRoute(
          path: ':key',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => _tourDetail(state.pathParameters['key']!),
              ),
              BlocProvider(create: (_) => _voice()),
            ],
            child: const TourConfirmPage(),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/tour-run/:key',
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => TourBloc(
              robot: getIt<RobotController>(),
              tours: getIt<TourRepository>(),
              tourKey: state.pathParameters['key']!,
            )..add(const TourStarted()),
          ),
          BlocProvider(create: (_) => _voice()),
        ],
        child: const TourRunPage(),
      ),
    ),
    GoRoute(
      path: '/tour-done/:key',
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => _tourDetail(state.pathParameters['key']!),
          ),
          BlocProvider(create: (_) => _voice()),
        ],
        child: const TourDonePage(),
      ),
    ),

    // 학교 개요
    GoRoute(
      path: AppRoutes.schoolOverview,
      builder: (context, state) => const SchoolOverviewPage(),
      routes: [
        GoRoute(
          path: 'web',
          builder: (context, state) => SchoolWebPage(
            url: state.uri.queryParameters['url'] ?? '',
            title: state.uri.queryParameters['title'] ?? '',
          ),
        ),
      ],
    ),

    // 관리 모드. PIN을 지나면 PIN 화면은 쌓아 두지 않도록 형제 경로로 둔다.
    GoRoute(
      path: AppRoutes.adminPin,
      builder: (context, state) => BlocProvider(
        create: (_) => AdminPinCubit(getIt<AdminPinRepository>()),
        child: const AdminPinPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.adminHome,
      builder: (context, state) => BlocProvider(
        create: (_) => AdminHomeCubit(getIt<RobotController>()),
        child: const AdminHomePage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.adminRegion,
      builder: (context, state) => BlocProvider(
        create: (_) =>
            RegionListCubit(getIt<PlaceRepository>(), getIt<TourRepository>())
              ..load(),
        child: const AdminRegionPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.adminRules,
      builder: (context, state) => BlocProvider(
        create: (_) => AdminRulesCubit(getIt<RulesRepository>())..load(),
        child: const AdminRulesPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.adminRuleFile,
      builder: (context, state) {
        final kind = RulesFileKind.values
            .asNameMap()[state.pathParameters['file']];
        if (kind == null) return const AdminRulesPage();
        return BlocProvider(
          create: (_) => AdminRulesCubit(getIt<RulesRepository>())
            ..load()
            ..loadText(kind),
          child: AdminRuleFilePage(kind: kind),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.adminTts,
      builder: (context, state) => BlocProvider(
        create: (_) => AdminTtsCubit(
          robot: getIt<RobotController>(),
          settings: getIt<SpeechSettingsRepository>(),
        )..load(),
        child: const AdminTtsPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.adminPinChange,
      builder: (context, state) => BlocProvider(
        create: (_) => AdminPinChangeCubit(getIt<AdminPinRepository>()),
        child: const AdminPinChangePage(),
      ),
    ),
  ],
);

/// 화면마다 새로 만드는 음성 안내. 대본은 화면이 데이터를 불러온 뒤 넘긴다.
VoiceGuideCubit _voice() => VoiceGuideCubit(
  robot: getIt<RobotController>(),
  settings: getIt<SpeechSettingsRepository>(),
);

TourDetailCubit _tourDetail(String key) =>
    TourDetailCubit(tours: getIt<TourRepository>(), tourKey: key)..load();

final appRouter = createRouter();
