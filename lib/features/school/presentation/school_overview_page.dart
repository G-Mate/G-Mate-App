import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/design_system.dart';
import '../data/school_page_content.dart';
import 'widgets/school_page_view.dart';

/// 학교 개요. 광주소프트웨어마이스터고등학교를 소개하는 웹 페이지를 위아래로
/// 넘겨 읽는다. 내용은 앱에 고정해 둔다([schoolPageBlocks]).
class SchoolOverviewPage extends StatelessWidget {
  const SchoolOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GmHeaderScreen(
      title: '학교 개요',
      onBack: () => context.go(AppRoutes.home),
      // 사진 띠가 화면 끝까지 닿도록 여백은 페이지가 직접 둔다.
      contentPadding: EdgeInsets.zero,
      child: const SchoolPageView(
        blocks: schoolPageBlocks,
        credit: schoolPageCredit,
      ),
    );
  }
}
