import 'dart:async';
import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/app/di.dart';
import 'package:g_mate/app/routes.dart';
import 'package:g_mate/core/design_system.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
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
    expect(robot.goToSpeed, 10);
    expect((await getIt<AppSettingsRepository>().load()).speed, 10);
    expect(findText('1.0'), findsOneWidget);
  });

  testWidgets('이동 속도 칸에서 0.1씩 바꾸고 세 값일 때만 버튼이 선택 표시된다', (tester) async {
    final semantics = tester.ensureSemantics();
    useTabletView(tester);
    final robot = await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.adminHome));
    await tester.pumpAndSettle();

    bool selected(String label) => tester
        .getSemantics(find.bySemanticsLabel(label))
        .hasFlag(SemanticsFlag.isSelected);

    // 처음은 0.7 m/s, 보통이 선택돼 있다.
    expect(findText('0.7'), findsOneWidget);
    expect(findText('m/s'), findsOneWidget);
    expect(selected('보통'), isTrue);

    await tester.tap(find.bySemanticsLabel('0.1 빠르게'));
    await tester.pumpAndSettle();
    expect(findText('0.8'), findsOneWidget);
    expect(robot.goToSpeed, 8);
    expect((await getIt<AppSettingsRepository>().load()).speed, 8);
    // 0.8은 세 값이 아니라서 선택 표시가 없다.
    expect(selected('느리게'), isFalse);
    expect(selected('보통'), isFalse);
    expect(selected('빠르게'), isFalse);

    // 느리게(0.4)를 누르면 숫자도 바뀐다.
    await tester.tap(findText('느리게'));
    await tester.pumpAndSettle();
    expect(findText('0.4'), findsOneWidget);
    expect(selected('느리게'), isTrue);
    expect(robot.goToSpeed, 4);

    // 0.1 끝에서는 줄이는 버튼이 흐리고 눌러도 바뀌지 않는다.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.bySemanticsLabel('0.1 느리게'));
      await tester.pumpAndSettle();
    }
    expect(findText('0.1'), findsOneWidget);
    expect(robot.goToSpeed, 1);
    final lessOpacity = tester.widget<Opacity>(
      find.ancestor(
        of: find.byIcon(Icons.remove_rounded),
        matching: find.byType(Opacity),
      ),
    );
    expect(lessOpacity.opacity, 0.35);

    // 1.5 끝에서는 늘리는 버튼이 흐리다.
    for (var i = 0; i < 16; i++) {
      await tester.tap(find.bySemanticsLabel('0.1 빠르게'));
      await tester.pumpAndSettle();
    }
    expect(findText('1.5'), findsOneWidget);
    expect(robot.goToSpeed, 15);
    final moreOpacity = tester.widget<Opacity>(
      find.ancestor(
        of: find.byIcon(Icons.add_rounded),
        matching: find.byType(Opacity),
      ),
    );
    expect(moreOpacity.opacity, 0.35);
    expect(tester.takeException(), isNull);
    semantics.dispose();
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

  testWidgets('규칙 파일 화면에서 파일마다 받고 내용을 본다', (tester) async {
    useTabletView(tester);
    final remote = FakeRulesRemote({
      RulesFileKind.tags: readAssetRuleFiles().tagRules.replaceFirst(
        'place: 이동',
        'place: 길안내',
      ),
    });
    await registerTestDependencies(rulesRemote: remote);
    await tester.pumpWidget(testApp(AppRoutes.adminHome));
    await tester.pumpAndSettle();
    await tester.ensureVisible(findText('규칙 파일'));
    expect(findText('파일 3개'), findsOneWidget);

    await tester.tap(findText('규칙 파일'));
    await tester.pumpAndSettle();
    expect(findText('음성 안내와 명령'), findsOneWidget);
    expect(findText('설정 기본값'), findsOneWidget);
    expect(findText('태그 규칙'), findsOneWidget);
    expect(findText('앱에 들어 있는 기본 규칙'), findsNWidgets(3));
    // 이름 옆에 파일명이 보이고, 받는 주소와 되돌리기는 화면에 없다.
    expect(findText('voice-commands.yaml'), findsOneWidget);
    expect(findText('app-defaults.yaml'), findsOneWidget);
    expect(findText('tag-rules.yaml'), findsOneWidget);
    expect(findTextContaining('example.test'), findsNothing);
    expect(findTextContaining('되돌리'), findsNothing);

    // 태그 규칙 줄의 [받기]만 받는다.
    await tester.tap(find.widgetWithText(GmButton, '받기').at(2));
    await tester.pumpAndSettle();
    expect(remote.fetched, ['tag-rules.yaml']);
    expect(findText('새 규칙을 받았어요. 다음 화면부터 적용돼요'), findsOneWidget);
    expect(findText('앱에 들어 있는 기본 규칙'), findsNWidgets(2));

    // 못 받은 파일은 이유가 보이고 [다시 받기]가 된다.
    await tester.tap(find.widgetWithText(GmButton, '받기').first);
    await tester.pumpAndSettle();
    expect(findText('인터넷에 연결하지 못했어요. 쓰던 규칙은 그대로예요'), findsOneWidget);
    expect(findText('다시 받기'), findsOneWidget);

    // 줄을 누르면 지금 쓰는 파일의 내용을 읽는다. 주석도 같이 보인다.
    await tester.tap(findText('태그 규칙'));
    await tester.pumpAndSettle();
    expect(findText('태그 규칙'), findsOneWidget);
    expect(findText('tag-rules.yaml'), findsOneWidget);
    expect(
      find.textContaining('place: 길안내', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('# G-Mate 태그 규칙', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('규칙 파일 화면에서 모두 받기는 파일마다 결과를 따로 보여 준다', (tester) async {
    useTabletView(tester);
    final remote = FakeRulesRemote({
      RulesFileKind.tags: readAssetRuleFiles().tagRules,
    })..errors[RulesFileKind.voice] = TimeoutException('slow');
    await registerTestDependencies(rulesRemote: remote);
    await tester.pumpWidget(testApp(AppRoutes.adminRules));
    await tester.pumpAndSettle();

    await tester.tap(findText('모두 받기'));
    await tester.pumpAndSettle();
    expect(findText('새 규칙을 받았어요. 다음 화면부터 적용돼요'), findsOneWidget);
    expect(findText('시간이 오래 걸려 멈췄어요. 쓰던 규칙은 그대로예요'), findsOneWidget);
    expect(findText('인터넷에 연결하지 못했어요. 쓰던 규칙은 그대로예요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('규칙 파일 내용 보기에서 이 파일만 받는다', (tester) async {
    useTabletView(tester);
    final remote = FakeRulesRemote({
      RulesFileKind.voice: readAssetRuleFiles().voiceCommands,
    });
    await registerTestDependencies(rulesRemote: remote);
    await tester.pumpWidget(
      testApp(AppRoutes.adminRuleFilePath(RulesFileKind.voice.name)),
    );
    await tester.pumpAndSettle();
    expect(findText('음성 안내와 명령'), findsOneWidget);
    expect(findText('voice-commands.yaml'), findsOneWidget);
    expect(findTextContaining('example.test'), findsNothing);

    await tester.tap(findText('받기'));
    await tester.pumpAndSettle();
    expect(remote.fetched, ['voice-commands.yaml']);
    expect(findText('새 규칙을 받았어요. 다음 화면부터 적용돼요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
