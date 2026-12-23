import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/app/routes.dart';
import 'package:g_mate/core/design_system.dart';
import 'package:g_mate/core/robot/robot_sequence.dart';
import 'package:g_mate/features/home/presentation/home_page.dart';
import 'package:g_mate/features/school/presentation/school_web_page.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('코스를 골라 시퀀스가 끝나면 투어 끝을 거쳐 홈으로 돌아온다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies(
      stepDelay: const Duration(milliseconds: 400),
    );
    await tester.pumpWidget(testApp(AppRoutes.tourSelect));
    await tester.pumpAndSettle();
    expect(findText('어떤 코스로 둘러볼까요?'), findsOneWidget);

    // 가운데 코스 카드를 누르면 코스 확인으로 간다.
    await tester.tap(findText('첫 방문 코스'));
    await tester.pumpAndSettle();
    expect(findText('이 코스로 둘러볼까요?'), findsOneWidget);
    // 코스 확인에는 단계 수를 보이지 않는다.
    expect(findTextContaining('단계'), findsNothing);

    await tester.tap(findText('투어 시작'));
    await tester.pump();
    await tester.pump();
    expect(findText('투어 진행 중'), findsOneWidget);

    // 첫 단계를 알리면 진행이 보인다.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(findText('1 / 4 단계'), findsOneWidget);

    // 시퀀스를 다 재생하면 투어 끝으로 넘어간다.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(findText('둘러봐 주셔서\n고마워요'), findsOneWidget);

    await tester.tap(findText('처음으로'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('코스 이름과 투어 시작을 말하면 코스 확인을 거쳐 투어가 시작된다', (tester) async {
    useTabletView(tester);
    final robot = await registerTestDependencies(
      stepDelay: const Duration(seconds: 5),
    );
    await tester.pumpWidget(testApp(AppRoutes.tourSelect));
    await tester.pumpAndSettle();

    await hearCommand(tester, robot, '첫 방문 코스 보여 줘');
    await tester.pumpAndSettle();
    expect(findText('이 코스로 둘러볼까요?'), findsOneWidget);

    await hearCommand(tester, robot, '투어 시작');
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(findText('투어 진행 중'), findsOneWidget);

    // 재생 중에 '투어 중지'라고 하면 홈으로 돌아간다.
    await hearCommand(tester, robot, '투어 중지');
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('투어 중지는 한 번 더 묻고, 확인하면 홈으로 돌아간다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies(stepDelay: const Duration(seconds: 5));
    await tester.pumpWidget(testApp(AppRoutes.tourRun('seq-first-visit')));
    await tester.pump();
    await tester.pump();

    await tester.tap(findText('투어 중지'));
    await tester.pumpAndSettle();
    expect(findText('투어를 멈출까요?'), findsOneWidget);
    await tester.tap(findText('투어 중지').last);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('학교 개요는 학교 소개 페이지를 넘겨 읽는다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.schoolOverview));
    await tester.pumpAndSettle();
    expect(findText('학교 개요'), findsOneWidget);
    expect(findText('광주소프트웨어\n마이스터고등학교'), findsOneWidget);

    // 맨 아래까지 넘기면 QR 링크와 만든 팀이 보인다.
    await tester.scrollUntilVisible(
      findTextContaining('G-Mate'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(findText('학교 홈페이지'), findsOneWidget);
    expect(findText('입학 안내'), findsOneWidget);
    expect(findTextContaining('G-Mate'), findsOneWidget);
  });

  testWidgets('학교 개요 링크를 누르면 웹 화면이 열리고, 뒤로 가면 개요로 온다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.schoolOverview));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      findText('학교 홈페이지'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.ensureVisible(findText('학교 홈페이지'));
    await tester.pumpAndSettle();
    await tester.tap(findText('학교 홈페이지'));
    await tester.pumpAndSettle();
    expect(find.byType(SchoolWebPage), findsOneWidget);
    expect(findText('gsm.jge.hs.kr'), findsOneWidget);

    await tester.tap(find.byType(GmBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(SchoolWebPage), findsNothing);
    expect(findText('학교 개요'), findsOneWidget);
  });

  testWidgets('장소 태그는 장소 N곳 버튼이 되어 순서대로 펼쳐지고 설명은 그대로 보인다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies(
      sequences: const [
        RobotSequence(
          id: 'seq-places',
          name: '동아리 코스',
          description: '동아리방을 돌아봐요.\n장소: 설명 속 글은 그대로 보여요',
          tags: [tourSequenceTag, '장소:방송실', '장소:커뮤니티존', '장소:인쇄실'],
          stepCount: 3,
        ),
      ],
    );
    await tester.pumpWidget(testApp(AppRoutes.tourConfirm('seq-places')));
    await tester.pumpAndSettle();

    // 설명은 한 글자도 떼지 않고 보이고, 목록은 접혀 있다.
    expect(findTextContaining('설명 속 글은 그대로 보여요'), findsOneWidget);
    expect(findText('장소 3곳'), findsOneWidget);
    expect(findText('커뮤니티존'), findsNothing);

    await tester.tap(findText('장소 3곳'));
    await tester.pumpAndSettle();
    expect(findText('방송실'), findsOneWidget);
    expect(findText('커뮤니티존'), findsOneWidget);
    expect(findText('인쇄실'), findsOneWidget);

    await tester.tap(findText('장소 3곳'));
    await tester.pumpAndSettle();
    expect(findText('인쇄실'), findsNothing);
  });

  testWidgets('장소 태그가 없는 코스는 장소 버튼을 보이지 않는다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies();
    await tester.pumpWidget(testApp(AppRoutes.tourConfirm('seq-first-visit')));
    await tester.pumpAndSettle();

    expect(findText('이 코스로 둘러볼까요?'), findsOneWidget);
    expect(findTextContaining('장소 '), findsNothing);
  });
}
