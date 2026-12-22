import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/core/robot/robot_event.dart';
import 'package:g_mate/core/theme/app_theme.dart';
import 'package:g_mate/features/home/presentation/home_page.dart';
import 'package:g_mate/features/speech/data/in_memory_speech_settings_repository.dart';
import 'package:g_mate/features/speech/presentation/bloc/voice_guide_cubit.dart';
import 'package:g_mate/features/speech/presentation/voice_scripts.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('홈 화면에 인사와 주요 메뉴를 보여 주고 인사를 읽는다', (tester) async {
    useTabletView(tester);
    final robot = FakeRobotController(
      stepDelay: const Duration(milliseconds: 100),
    );
    addTearDown(robot.dispose);
    final spoken = <String>[];
    robot.events.listen((e) {
      if (e is TtsStatusChanged && e.status == TtsStatus.started) {
        spoken.add(e.text);
      }
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: BlocProvider(
          create: (_) => VoiceGuideCubit(
            robot: robot,
            settings: InMemorySpeechSettingsRepository(),
          )..start(VoiceScripts.home),
          child: const HomePage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('도와드릴까요'), findsOneWidget);
    expect(find.text('길 찾기'), findsOneWidget);
    expect(find.text('학교 투어'), findsOneWidget);
    expect(find.text('학교 개요'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 150));
    expect(spoken, ['무엇을 도와드릴까요? 원하는 메뉴를 골라 주세요.']);
  });
}
