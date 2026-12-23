import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/robot/fake_robot_controller.dart';
import 'package:g_mate/features/speech/data/in_memory_speech_settings_repository.dart';
import 'package:g_mate/features/speech/domain/voice_script.dart';
import 'package:g_mate/features/speech/presentation/bloc/voice_guide_cubit.dart';
import 'package:g_mate/features/speech/presentation/widgets/voice_indicator.dart';

void main() {
  late FakeRobotController robot;
  late VoiceGuideCubit voice;

  setUp(() {
    robot = FakeRobotController(
      stepDelay: const Duration(milliseconds: 100),
      listenDuration: const Duration(seconds: 30),
    );
    voice = VoiceGuideCubit(
      robot: robot,
      settings: InMemorySpeechSettingsRepository(),
    );
  });

  /// 테스트가 끝날 때 남은 타이머가 없게 정리하는 testWidgets.
  void t(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      // 가짜 시간 안이라 끝을 기다리지 않고 부르기만 한다.
      unawaited(robot.finishConversation());
      unawaited(voice.close());
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
      unawaited(robot.dispose());
      await tester.pump();
    });
  }

  Future<void> pumpIndicator(
    WidgetTester tester, {
    ThemeData? theme,
    bool disableAnimations = false,
    VoidCallback? onBackgroundTap,
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 로봇 이벤트를 듣기 시작하려면 대본을 시작해야 한다.
    await voice.start(const VoiceScript());
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
        home: BlocProvider.value(
          value: voice,
          child: Scaffold(
            body: Stack(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: TextButton(
                    onPressed: onBackgroundTap,
                    child: const Text('뒤 버튼'),
                  ),
                ),
                const VoiceIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  final bar = find.byKey(const ValueKey('voice-bar-0'));
  Finder listeningFinder() => find.bySemanticsLabel('듣고 있어요');

  double barHeight(WidgetTester tester, int i) =>
      tester.getSize(find.byKey(ValueKey('voice-bar-$i'))).height;

  /// temi가 듣기 시작할 때까지(묻는 말을 읽고 나서) 시간을 보낸다.
  Future<void> startListening(WidgetTester tester) async {
    await robot.askQuestion('말씀해 주세요');
    for (var i = 0; i < 60 && bar.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 300));
  }

  t('평소에는 아무것도 보이지 않는다', (tester) async {
    await pumpIndicator(tester);
    expect(bar, findsNothing);
    expect(tester.takeException(), isNull);
  });

  t('temi가 듣는 중이면 앱이 묻지 않았어도 막대가 보이고 끝나면 사라진다', (tester) async {
    await pumpIndicator(tester);
    // 앱 단계는 idle인 채로 temi만 듣는다("헤이 temi"로 시작한 경우).
    await startListening(tester);
    expect(bar, findsOneWidget);
    expect(listeningFinder(), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-bar-2')), findsOneWidget);

    await robot.finishConversation();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(bar, findsNothing);
  });

  t('동그라미는 지름 56이고 오른쪽 위에서 12 떨어져 있다', (tester) async {
    await pumpIndicator(tester);
    await startListening(tester);
    final circle = find.ancestor(of: bar, matching: find.byType(DecoratedBox));
    final rect = tester.getRect(circle.first);
    expect(rect.width, 56);
    expect(rect.height, 56);
    expect(rect.top, 12);
    expect(1280 - rect.right, 12);
    expect(barHeight(tester, 0), lessThanOrEqualTo(26));
    expect(tester.getSize(bar).width, 5);
  });

  t('막대 높이가 시간에 따라 변하고 서로 엇갈린다', (tester) async {
    await pumpIndicator(tester);
    await startListening(tester);
    final first = [for (var i = 0; i < 3; i++) barHeight(tester, i)];
    expect(first.toSet().length, greaterThan(1));
    await tester.pump(const Duration(milliseconds: 300));
    final later = [for (var i = 0; i < 3; i++) barHeight(tester, i)];
    expect(later, isNot(first));
    for (final h in [...first, ...later]) {
      expect(h, inInclusiveRange(26 * 0.35 - 0.01, 26.01));
    }
  });

  t('애니메이션 끄기 설정이면 14·26·14로 멈춘다', (tester) async {
    await pumpIndicator(tester, disableAnimations: true);
    await startListening(tester);
    expect([for (var i = 0; i < 3; i++) barHeight(tester, i)], [14, 26, 14]);
    await tester.pump(const Duration(milliseconds: 300));
    expect([for (var i = 0; i < 3; i++) barHeight(tester, i)], [14, 26, 14]);
  });

  t('알아들으면 말풍선이 되고, 듣기가 끝나도 보여 주는 동안은 남는다', (tester) async {
    await pumpIndicator(tester);
    await voice.start(
      const VoiceScript(
        commands: [
          VoiceCommand('list', ['장소 목록']),
        ],
      ),
    );
    await startListening(tester);
    expect(bar, findsOneWidget);

    robot.hearSpeech('장소 목록 알려 줘');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // 대화 상태는 idle로 돌아갔지만 알아들은 말은 그대로 보인다.
    expect(find.text('장소 목록'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(bar, findsNothing);
    final bubble = tester.getRect(
      find
          .ancestor(of: find.text('장소 목록'), matching: find.byType(DecoratedBox))
          .first,
    );
    expect(bubble.height, 56);
    expect(bubble.width, greaterThan(56));
    expect(1280 - bubble.right, 12);

    // 보여 주는 시간이 지나면 사라진다.
    await tester.pump(VoiceGuideCubit.defaultCommandDelay);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('장소 목록'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  t('어두운 테마와 밝은 테마의 색', (tester) async {
    Color barColor() =>
        ((tester.widget<Container>(bar)).decoration! as BoxDecoration).color!;
    Color background() =>
        (tester
                    .widget<DecoratedBox>(
                      find
                          .ancestor(
                            of: bar,
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as ShapeDecoration)
            .color!;

    await pumpIndicator(tester, theme: ThemeData.dark());
    await startListening(tester);
    expect(barColor(), const Color(0xFF2FBF71));
    expect(background(), const Color(0xFF1D1E21));
    await robot.finishConversation();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.pumpWidget(const SizedBox());
    await pumpIndicator(tester, theme: ThemeData.light());
    await startListening(tester);
    expect(barColor(), const Color(0xFF1E8A50));
    expect(background(), const Color(0xFFFFFFFF));
  });

  t('누르기를 막지 않는다', (tester) async {
    var taps = 0;
    await pumpIndicator(tester, onBackgroundTap: () => taps++);
    await startListening(tester);
    expect(bar, findsOneWidget);
    await tester.tap(find.text('뒤 버튼'), warnIfMissed: false);
    expect(taps, 1);
  });
}
