import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/app/routes.dart';
import 'package:g_mate/features/guide/presentation/widgets/keep_all_text.dart';
import 'package:g_mate/features/home/presentation/home_page.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('홈에서 장소를 골라 안내를 받고 다시 홈으로 돌아온다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies(
      stepDelay: const Duration(milliseconds: 400),
    );
    await tester.pumpWidget(testApp(AppRoutes.home));
    await tester.pump();

    await tester.tap(find.text('길 찾기'));
    await tester.pumpAndSettle();
    expect(find.text('어디로 갈까요?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '교장');
    await tester.pumpAndSettle();
    expect(find.text('교장실'), findsOneWidget);
    expect(find.text('보건실'), findsNothing);

    await tester.tap(find.text('교장실'));
    // 장소 확인의 평면도 미리보기는 계속 돌아가므로 정해진 시간만큼만 그린다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('이곳으로 안내할까요?'), findsOneWidget);

    // 미리보기가 전체 보기로 물러난 뒤 이동 중 화면으로 넘어간다.
    await tester.tap(find.text('안내 시작'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.textContaining('안내하고 있어요'), findsOneWidget);

    // Fake 로봇이 시퀀스를 다 재생하면 도착으로 넘어간다.
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.text('도착했어요'), findsOneWidget);
    expect(find.byType(KeepAllText), findsOneWidget);

    await tester.tap(find.text('마침'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('센터에 없는 시퀀스는 재생하지 못했다고 알려 준다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies(sequences: const []);
    await tester.pumpWidget(testApp(AppRoutes.guiding('print_room')));
    await tester.pump();
    await tester.pump();

    expect(find.text('장소를 찾을 수 없어요'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('안내 중지는 한 번 더 묻고, 확인하면 홈으로 돌아간다', (tester) async {
    useTabletView(tester);
    await registerTestDependencies(stepDelay: const Duration(seconds: 2));
    await tester.pumpWidget(testApp(AppRoutes.guiding('seq-principal')));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('안내 중지'));
    await tester.pumpAndSettle();
    expect(find.text('안내를 멈출까요?'), findsOneWidget);

    // [계속하기]면 안내를 이어 간다.
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    expect(find.text('안내를 멈출까요?'), findsNothing);
    expect(find.textContaining('안내하고 있어요'), findsOneWidget);

    await tester.tap(find.text('안내 중지'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('안내 중지').last);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });
}
