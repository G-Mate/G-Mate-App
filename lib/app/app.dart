import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/robot/fake_robot_controller.dart';
import '../core/robot/robot_controller.dart';
import '../core/theme/app_theme.dart';
import '../features/place/domain/floor_repository.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/domain/app_settings_repository.dart';
import '../features/settings/presentation/bloc/app_settings_cubit.dart';
import '../features/speech/domain/speech_settings_repository.dart';
import '../features/speech/presentation/bloc/dev_voice_cubit.dart';
import '../features/speech/presentation/dev_voice_input.dart';
import 'di.dart';
import 'router.dart';

/// 앱 뿌리. 앱 설정(화면 테마, 지역, 이동 속도)을 불러와 모든 화면에 나눠 준다.
/// 테마는 설정을 바꾸면 바로 바뀐다.
class GMateApp extends StatelessWidget {
  /// [router]를 주지 않으면 앱의 기본 경로를 쓴다. [devVoice]는 개발용 음성 입력 버튼.
  const GMateApp({super.key, this.router, this.devVoice = true});

  final GoRouter? router;
  final bool devVoice;

  @override
  Widget build(BuildContext context) {
    final robot = getIt<RobotController>();
    final router = this.router ?? appRouter;
    return BlocProvider(
      create: (_) => AppSettingsCubit(
        robot: robot,
        settings: getIt<AppSettingsRepository>(),
        speech: getIt<SpeechSettingsRepository>(),
        floors: getIt<FloorRepository>(),
      )..load(),
      child: BlocBuilder<AppSettingsCubit, AppSettings>(
        buildWhen: (a, b) => a.theme != b.theme,
        builder: (context, settings) => MaterialApp.router(
          title: 'G-Mate',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.theme == ThemeChoice.light
              ? ThemeMode.light
              : ThemeMode.dark,
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          // 개발용 빌드에서 Fake 로봇을 쓸 때만 음성 명령을 글로 넣는 버튼을 둔다.
          builder: devVoice && kDebugMode && robot is FakeRobotController
              ? (context, child) => BlocProvider(
                  create: (_) => DevVoiceCubit(robot),
                  child: Stack(
                    children: [
                      child!,
                      DevVoiceInput(
                        navigatorKey: router.routerDelegate.navigatorKey,
                      ),
                    ],
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
