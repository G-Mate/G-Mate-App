import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g_mate/core/theme/app_theme.dart';
import 'package:g_mate/features/home/presentation/widgets/menu_carousel.dart';

void main() {
  final taps = <String>[];

  setUp(taps.clear);

  List<HomeMenuItem> items() => [
    for (final name in ['개요', '길찾기', '투어'])
      HomeMenuItem(
        title: name,
        description: '$name 설명',
        icon: Icons.circle,
        onTap: () => taps.add(name),
      ),
  ];

  Future<void> pumpCarousel(
    WidgetTester tester, {
    Size size = const Size(747, 800),
    Duration idleReset = MenuCarousel.defaultIdleReset,
    bool disableAnimations = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(
            body: MenuCarousel(items: items(), idleReset: idleReset),
          ),
        ),
      ),
    );
  }

  /// 가운데에 와 있는 메뉴(제목이 가장 큰 것).
  String centered(WidgetTester tester) {
    String? best;
    var bestY = double.infinity;
    final h = tester.view.physicalSize.height;
    for (final name in ['개요', '길찾기', '투어']) {
      final y =
          (tester.getCenter(find.text(name, skipOffstage: false)).dy - h / 2)
              .abs();
      if (y < bestY) {
        bestY = y;
        best = name;
      }
    }
    return best!;
  }

  Future<void> swipeUp(WidgetTester tester, double distance) async {
    final g = await tester.startGesture(const Offset(300, 400));
    await g.moveBy(Offset(0, -distance / 2));
    await g.moveBy(Offset(0, -distance / 2));
    await g.up();
    await tester.pumpAndSettle();
  }

  testWidgets('처음에는 길 찾기가 가운데에 있고 세 메뉴가 모두 보인다', (tester) async {
    await pumpCarousel(tester);
    expect(centered(tester), '길찾기');
    for (final name in ['개요', '길찾기', '투어']) {
      expect(find.text(name), findsOneWidget);
    }
    // 가운데 줄만 설명이 보인다.
    final center = tester.widget<Opacity>(
      find.ancestor(of: find.text('길찾기 설명'), matching: find.byType(Opacity)),
    );
    final top = tester.widget<Opacity>(
      find.ancestor(of: find.text('개요 설명'), matching: find.byType(Opacity)),
    );
    expect(center.opacity, 1);
    expect(top.opacity, 0);
  });

  testWidgets('60 이상 밀고 놓으면 한 칸 넘어가고, 끝없이 이어진다', (tester) async {
    await pumpCarousel(tester);
    await swipeUp(tester, 70);
    expect(centered(tester), '투어');
    await swipeUp(tester, 70);
    expect(centered(tester), '개요');
    await swipeUp(tester, 70);
    expect(centered(tester), '길찾기');
  });

  testWidgets('아래로 밀면 이전 칸으로 간다', (tester) async {
    await pumpCarousel(tester);
    await swipeUp(tester, -70);
    expect(centered(tester), '개요');
  });

  testWidgets('60보다 조금 밀고 천천히 놓으면 제자리로 돌아온다', (tester) async {
    await pumpCarousel(tester);
    final g = await tester.startGesture(const Offset(300, 400));
    await g.moveBy(const Offset(0, -20));
    await g.moveBy(const Offset(0, -20));
    await tester.pump(const Duration(seconds: 1));
    await g.up();
    await tester.pumpAndSettle();
    expect(centered(tester), '길찾기');
  });

  testWidgets('한 번에 한 칸만 넘어간다', (tester) async {
    await pumpCarousel(tester);
    await swipeUp(tester, 700);
    expect(centered(tester), '투어');
  });

  testWidgets('빠르게 튕기면 짧게 밀어도 다음 칸으로 간다', (tester) async {
    await pumpCarousel(tester);
    await tester.fling(find.byType(MenuCarousel), const Offset(0, -30), 2000);
    await tester.pumpAndSettle();
    expect(centered(tester), '투어');
  });

  testWidgets('놓으면 0.3초 안에 칸에 멈추고, 애니메이션 끄기에서는 바로 멈춘다', (tester) async {
    await pumpCarousel(tester);
    final g = await tester.startGesture(const Offset(300, 400));
    await g.moveBy(const Offset(0, -100));
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.hasRunningAnimations, isFalse);
    expect(centered(tester), '투어');
  });

  testWidgets('애니메이션 끄기 설정이면 놓자마자 바로 이동한다', (tester) async {
    await pumpCarousel(tester, disableAnimations: true);
    final g = await tester.startGesture(const Offset(300, 400));
    await g.moveBy(const Offset(0, -100));
    await g.up();
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(centered(tester), '투어');
  });

  testWidgets('밀지 않고 누르면 어느 줄이든 가운데로 옮기지 않고 바로 연다', (tester) async {
    await pumpCarousel(tester);
    await tester.tapAt(const Offset(300, 100)); // 위 줄
    await tester.tapAt(const Offset(300, 400)); // 가운데 줄
    await tester.tapAt(const Offset(300, 700)); // 아래 줄
    expect(taps, ['개요', '길찾기', '투어']);
    expect(centered(tester), '길찾기');
  });

  testWidgets('12 이상 움직이면 밀기로 보고 누름으로 열지 않는다', (tester) async {
    await pumpCarousel(tester);
    final g = await tester.startGesture(const Offset(300, 100));
    await g.moveBy(const Offset(0, -14));
    await g.up();
    await tester.pumpAndSettle();
    expect(taps, isEmpty);

    final g2 = await tester.startGesture(const Offset(300, 100));
    await g2.moveBy(const Offset(0, -8));
    await g2.up();
    await tester.pumpAndSettle();
    expect(taps, ['개요']);
  });

  testWidgets('30초 동안 조작이 없으면 길 찾기로 되돌린다', (tester) async {
    await pumpCarousel(tester);
    await swipeUp(tester, 70);
    expect(centered(tester), '투어');
    await tester.pump(const Duration(seconds: 29));
    expect(centered(tester), '투어');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(centered(tester), '길찾기');
  });

  testWidgets('조작하면 30초를 다시 센다', (tester) async {
    await pumpCarousel(tester);
    await swipeUp(tester, 70);
    await tester.pump(const Duration(seconds: 20));
    await tester.tapAt(const Offset(300, 700));
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(centered(tester), '투어');
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(centered(tester), '길찾기');
  });

  testWidgets('다른 화면이 덮였다가 돌아오면 길 찾기로 되돌린다', (tester) async {
    tester.view.physicalSize = const Size(747, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        theme: AppTheme.dark(),
        home: Scaffold(body: MenuCarousel(items: items())),
      ),
    );
    await swipeUp(tester, 70);
    expect(centered(tester), '투어');

    nav.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold()),
    );
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(centered(tester), '길찾기');
  });

  testWidgets('세 메뉴를 화면 읽기에서 모두 버튼으로 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpCarousel(tester);
    for (final label in ['개요. 개요 설명', '길찾기. 길찾기 설명', '투어. 투어 설명']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        matchesSemantics(
          label: label,
          isButton: true,
          hasTapAction: true,
          hasEnabledState: false,
        ),
      );
    }
    handle.dispose();
  });

  for (final size in [
    const Size(747, 800), // 1280x800의 오른쪽 메뉴 영역
    const Size(560, 600), // 같은 비율의 작은 화면
    const Size(747, 600), // 더 낮은 화면
    const Size(747, 1000), // 더 높은 화면
  ]) {
    testWidgets(
      '${size.width.toInt()}x${size.height.toInt()}에서 넘치지 않고 2:4:2 비율을 지킨다',
      (tester) async {
        await pumpCarousel(tester, size: size);
        expect(tester.takeException(), isNull);
        final h = size.height;
        final k = h / 800;
        // 위·가운데·아래 줄 글자 중심이 200k·400k·700k 근처.
        final overview = tester.getCenter(find.text('개요')).dy;
        final way = tester.getCenter(find.text('길찾기')).dy;
        final tour = tester.getCenter(find.text('투어')).dy;
        expect(overview, closeTo(100 * k, 8 * k + 1));
        expect(way, closeTo(400 * k - 23.5 * k, 12 * k + 1));
        expect(tour, closeTo(700 * k, 8 * k + 1));
        await swipeUp(tester, 70);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
