import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/app/di.dart';
import 'package:g_mate/app/routes.dart';
import 'package:g_mate/core/design_system.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/core/robot/robot_speed.dart';
import 'package:g_mate/features/admin/domain/admin_pin_repository.dart';
import 'package:g_mate/features/admin/presentation/admin_pin_change_page.dart';
import 'package:g_mate/features/admin/presentation/admin_pin_page.dart';
import 'package:g_mate/features/admin/presentation/admin_tts_page.dart';
import 'package:g_mate/features/home/presentation/home_page.dart';
import 'package:g_mate/features/rules/domain/rules_files.dart';
import 'package:g_mate/features/settings/domain/app_settings.dart';
import 'package:g_mate/features/settings/domain/app_settings_repository.dart';

import '../features/rules/rules_fakes.dart';
import '../flutter_test_config.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('홈 남색 패널을 길게 누르고 PIN을 넣으면 관리 모드 메인으로 간다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.home));
    await tester.pump();

    final gesture = await tester.startGesture(
      tester.getCenter(findText('무엇을\n도와드릴까요?')),
    );
    await tester.pump(HomePage.adminHoldDuration);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(AdminPinPage), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.tap(findText('0'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(findText('설정'), findsOneWidget);
    expect(findText('음성 설정'), findsOneWidget);

    // 장소·투어는 센터 시퀀스로 관리하므로 관리 모드에는 항목이 없다.
    expect(findText('장소 관리'), findsNothing);
    expect(findText('투어 관리'), findsNothing);

    await tester.tap(findText('음성 설정'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminTtsPage), findsOneWidget);

    // 뒤로 가면 관리 모드 메인으로 돌아온다.
    await tester.tap(find.byType(GmBackButton));
    await tester.pumpAndSettle();
    expect(findText('설정'), findsOneWidget);
  });

  testWidgets('홈 남색 패널을 짧게 누르면 아무 일도 없다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.home));
    await tester.pump();

    await tester.longPress(findText('무엇을\n도와드릴까요?'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminPinPage), findsNothing);
  });
  testWidgets('관리 모드 메인에서 PIN을 바꾸면 새 PIN으로만 들어간다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.adminHome));
    await tester.pumpAndSettle();

    await tester.tap(findText('PIN 변경'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminPinChangePage), findsOneWidget);

    Future<void> type(String digits) async {
      for (final d in digits.split('')) {
        await tester.tap(findText(d));
        await tester.pump();
      }
    }

    await type('0000');
    await type('1357');
    await type('1357');
    await tester.pumpAndSettle();

    expect(find.byType(AdminPinChangePage), findsNothing);
    expect(findText('설정'), findsOneWidget);
    expect(findText('PIN을 바꿨어요'), findsOneWidget);
    final pins = getIt<AdminPinRepository>();
    expect(await pins.verify('1357'), isTrue);
    expect(await pins.verify('0000'), isFalse);
  });

  testWidgets('설정에서 화면 테마와 이동 속도를 바꾸면 저장하고 temi에 알린다', (tester) async {
    useTabletView(tester);
    final robot = await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.adminHome));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
    await tester.tap(findText('밝게'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.light,
    );
    expect(
      (await getIt<AppSettingsRepository>().load()).theme,
      ThemeChoice.light,
    );

    await tester.tap(findText('빠르게'));
    await tester.pumpAndSettle();
    expect(robot.goToSpeed, RobotSpeed.high);
    expect(
      (await getIt<AppSettingsRepository>().load()).speed,
      RobotSpeed.high,
    );
  });

  testWidgets('지역을 고르면 그 지역의 장소와 투어만 보인다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies(
      sequences: [
        RobotSequence(
          id: 'a',
          name: '교무실',
          tags: [placeSequenceTag, '1층', '실내'],
        ),
        RobotSequence(
          id: 'b',
          name: '운동장',
          tags: [placeSequenceTag, '1층', '실외'],
        ),
        RobotSequence(id: 'c', name: '음악실', tags: [placeSequenceTag, '2층']),
      ],
    );
    await tester.pumpWidget(testApp(AppRoutes.adminHome));
    await tester.pumpAndSettle();
    expect(findText('전체'), findsOneWidget);

    await tester.tap(findText('지역'));
    await tester.pumpAndSettle();
    expect(findText('1층 내부'), findsOneWidget);
    expect(findText('1층 외부'), findsOneWidget);
    expect(findText('장소 1곳'), findsNWidgets(3));

    await tester.tap(findText('1층 외부'));
    await tester.pumpAndSettle();
    expect((await getIt<AppSettingsRepository>().load()).region, '1층 외부');

    // 장소 선택에는 고른 지역의 장소만 나온다.
    await tester.pumpWidget(testApp(AppRoutes.placeSelect));
    await tester.pumpAndSettle();
    expect(findText('운동장'), findsOneWidget);
    expect(findText('교무실'), findsNothing);
    expect(findText('음악실'), findsNothing);
  });

  testWidgets('음성 설정을 저장하면 temi 목소리에도 바로 적용한다', (tester) async {
    useTabletView(tester);
    final robot = await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.adminTts));
    await tester.pumpAndSettle();

    await tester.tap(findText('남성'));
    await tester.pump();
    await tester.tap(findText('저장'));
    await tester.pumpAndSettle();

    expect(robot.ttsVoice?.male, isTrue);
  });

  testWidgets('규칙 파일 화면에서 규칙을 받고 기본 규칙으로 되돌린다', (tester) async {
    useTabletView(tester);
    final remote = FakeRulesRemote(readAssetRuleFiles());
    await registerTestDependencies(rulesRemote: remote);
    await tester.pumpWidget(testApp(AppRoutes.adminHome));
    await tester.pumpAndSettle();
    // 설정 줄에 지금 규칙의 출처가 보인다.
    expect(findText('규칙 파일'), findsOneWidget);
    expect(findText('앱 기본 규칙'), findsOneWidget);

    await tester.ensureVisible(findText('규칙 파일'));
    await tester.tap(findText('규칙 파일'));
    await tester.pumpAndSettle();
    expect(findText('앱 기본 규칙'), findsOneWidget);
    expect(findText('받은 적 없음'), findsOneWidget);
    expect(findText('example.test/rules'), findsOneWidget);
    expect(findText('버튼을 누르면 새 규칙을 받아 와요'), findsOneWidget);
    // 이미 기본 규칙이면 되돌리기는 누를 수 없다.
    expect(
      tester
          .widget<GmButton>(find.widgetWithText(GmButton, '기본 규칙으로 되돌리기'))
          .onPressed,
      isNull,
    );

    await tester.tap(findText('지금 받기'));
    await tester.pumpAndSettle();
    expect(findText('새 규칙을 받아 저장했어요'), findsOneWidget);
    expect(findText('방금 받은 규칙'), findsOneWidget);
    expect(findText('받은 적 없음'), findsNothing);

    remote.result = null;
    await tester.tap(findText('지금 받기'));
    await tester.pumpAndSettle();
    expect(findText('인터넷에 연결하지 못했어요'), findsOneWidget);
    expect(findText('다시 받기'), findsOneWidget);

    await tester.tap(findText('기본 규칙으로 되돌리기'));
    await tester.pumpAndSettle();
    expect(findText('기본 규칙으로 되돌릴까요?'), findsOneWidget);
    await tester.tap(findText('취소'));
    await tester.pumpAndSettle();
    expect(findText('기본 규칙으로 되돌렸어요'), findsNothing);

    await tester.tap(findText('기본 규칙으로 되돌리기'));
    await tester.pumpAndSettle();
    await tester.tap(findText('되돌리기'));
    await tester.pumpAndSettle();
    expect(findText('기본 규칙으로 되돌렸어요'), findsOneWidget);
    expect(findText('앱 기본 규칙'), findsOneWidget);

    // 돌아가면 설정 줄의 출처도 바뀌어 있다.
    await tester.tap(find.byType(GmBackButton));
    await tester.pumpAndSettle();
    expect(findText('앱 기본 규칙'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('규칙 파일 화면: 받지 못한 이유별 글', (tester) async {
    useTabletView(tester);
    final remote = FakeRulesRemote(null)..error = TimeoutException('slow');
    await registerTestDependencies(rulesRemote: remote);
    await tester.pumpWidget(testApp(AppRoutes.adminRules));
    await tester.pumpAndSettle();

    await tester.tap(findText('지금 받기'));
    await tester.pumpAndSettle();
    expect(findText('시간이 오래 걸려서 멈췄어요'), findsOneWidget);

    remote
      ..error = null
      ..result = RulesFiles(
        voiceCommands: 'version: 1',
        tagRules: 'version: 1',
        appDefaults: 'version: 1',
      );
    await tester.tap(findText('다시 받기'));
    await tester.pumpAndSettle();
    expect(findText('받은 규칙 파일에 잘못된 곳이 있어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
