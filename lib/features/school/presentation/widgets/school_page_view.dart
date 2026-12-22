import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../app/routes.dart';
import '../../../../core/design_system.dart';
import '../../domain/school_page.dart';

/// 학교 개요 페이지. 블록을 웹 페이지처럼 위에서 아래로 그린다.
///
/// - 맨 앞 배너: 위에 큰 띠, 그 아래 왼쪽에 큰 학교 이름, 오른쪽에 소개 글.
///   배너 바로 뒤의 소제목과 글은 이 오른쪽 소개 글로 쓴다.
/// - 소제목: 큰 제목과 작은 설명.
/// - 카드: 셋 이하면 한 줄씩(이름 | 설명), 더 많으면 두 칸으로 나눈 줄.
/// - 링크: 네 칸 QR 카드. 누르면 앱 안에서 연다.
/// - 맨 아래: 만든 팀 한 줄.
class SchoolPageView extends StatelessWidget {
  const SchoolPageView({
    super.key,
    required this.blocks,
    this.credit,
    this.sideInset = AppSpacing.panelPadding,
  });

  final List<SchoolBlock> blocks;
  final String? credit;

  /// 좌우 여백.
  final double sideInset;

  /// 섹션과 섹션 사이 간격.
  static const _sectionGap = 56.0;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    var i = 0;
    Widget padded(Widget child) => Padding(
      padding: EdgeInsets.symmetric(horizontal: sideInset),
      child: child,
    );

    // 맨 앞 배너와 그 뒤의 소개 글.
    if (blocks.isNotEmpty && blocks.first.type == SchoolBlockType.hero) {
      final hero = blocks.first;
      i = 1;
      if (i < blocks.length && blocks[i].type == SchoolBlockType.heading) i++;
      var intro = '';
      if (i < blocks.length && blocks[i].type == SchoolBlockType.text) {
        intro = blocks[i].body;
        i++;
      }
      children.add(_Hero(block: hero, intro: intro, sideInset: sideInset));
    }

    for (; i < blocks.length; i++) {
      final block = blocks[i];
      switch (block.type) {
        case SchoolBlockType.heading:
          children.add(const SizedBox(height: _sectionGap));
          children.add(padded(_Heading(block: block)));
        case SchoolBlockType.cards:
          children.add(const SizedBox(height: 28));
          children.add(padded(_Cards(cards: block.cards)));
        case SchoolBlockType.text:
          children.add(const SizedBox(height: AppSpacing.md));
          children.add(
            padded(
              _Paragraphs(
                block.body,
                style: context.textStyles.bodyLarge?.copyWith(
                  color: context.appColors.textSecondary,
                ),
              ),
            ),
          );
        case SchoolBlockType.hero:
          break;
        case SchoolBlockType.link:
          // 이어진 링크는 한 격자로.
          final links = [block];
          while (i + 1 < blocks.length &&
              blocks[i + 1].type == SchoolBlockType.link) {
            links.add(blocks[++i]);
          }
          children.add(const SizedBox(height: 32));
          children.add(padded(_LinkGrid(links: links)));
      }
    }

    final credit = this.credit;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.panelPadding),
      children: [
        ...children,
        if (credit != null) ...[
          const SizedBox(height: 40),
          Center(
            child: Text(
              credit,
              style: context.textStyles.bodySmall?.copyWith(
                color: context.appColors.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 큰 띠 사진 자리와 학교 이름, 소개 글.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.block,
    required this.intro,
    required this.sideInset,
  });

  final SchoolBlock block;
  final String intro;
  final double sideInset;

  static const _bannerHeight = 264.0;
  static const _titleWidth = 520.0;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    final lines = intro
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: _bannerHeight,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2B4FB5), AppColors.primary],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(sideInset, 40, sideInset, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: _titleWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Paragraphs(
                      block.title,
                      style: text.bodyMedium?.copyWith(
                        color: semantic.textSecondary,
                        fontSize: 26,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GmKeepAllText(
                      block.body,
                      style: text.displaySmall?.copyWith(
                        fontSize: 56,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -56 * 0.025,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 60),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (n, line) in lines.indexed) ...[
                      if (n > 0) const SizedBox(height: 16),
                      GmKeepAllText(
                        line.trim(),
                        style: text.bodyMedium?.copyWith(
                          fontSize: 26,
                          height: 1.5,
                          color: n == 0
                              ? context.colors.onSurface
                              : semantic.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.block});

  final SchoolBlock block;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Paragraphs(
          block.title,
          style: text.headlineLarge?.copyWith(
            fontSize: 46,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (block.body.isNotEmpty) ...[
          const SizedBox(height: 8),
          _Paragraphs(
            block.body,
            style: text.bodyMedium?.copyWith(
              fontSize: 26,
              height: 1.3,
              color: context.appColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// 카드 묶음. 줄마다 위에 가는 선이 있고 높이는 136이다.
/// 셋 이하면 이름과 설명을 한 줄에, 그보다 많으면 두 칸으로 나눈다.
class _Cards extends StatelessWidget {
  const _Cards({required this.cards});

  final List<SchoolCard> cards;

  static const _rowHeight = 136.0;

  @override
  Widget build(BuildContext context) {
    if (cards.length <= 3) {
      return Column(children: [for (final card in cards) _WideRow(card: card)]);
    }
    // 두 칸 격자. 홀수일 때 마지막 빈칸은 비운다.
    return Column(
      children: [
        for (var start = 0; start < cards.length; start += 2)
          Row(
            children: [
              for (var k = 0; k < 2; k++) ...[
                if (k > 0) const SizedBox(width: 48),
                Expanded(
                  child: start + k < cards.length
                      ? _GridRow(card: cards[start + k])
                      : const SizedBox(height: _rowHeight),
                ),
              ],
            ],
          ),
      ],
    );
  }
}

/// 한 줄 가득: 왼쪽에 이름(380), 오른쪽에 설명.
class _WideRow extends StatelessWidget {
  const _WideRow({required this.card});

  final SchoolCard card;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return Container(
      height: _Cards._rowHeight,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.appColors.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 380,
            child: GmKeepAllText(
              card.title,
              style: text.headlineMedium?.copyWith(
                fontSize: 38,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 40),
          Expanded(
            child: GmKeepAllText(
              card.body,
              style: text.bodyLarge?.copyWith(
                height: 1.45,
                color: context.appColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 두 칸 격자의 한 칸: 이름 아래에 설명.
class _GridRow extends StatelessWidget {
  const _GridRow({required this.card});

  final SchoolCard card;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return Container(
      height: _Cards._rowHeight,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.appColors.line)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GmKeepAllText(
            card.title,
            style: text.headlineSmall?.copyWith(
              height: 1.3,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (card.body.isNotEmpty) ...[
            const SizedBox(height: 6),
            GmKeepAllText(
              card.body,
              style: text.bodyMedium?.copyWith(
                height: 1.3,
                color: context.appColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 링크 격자: 네 칸 QR 카드.
class _LinkGrid extends StatelessWidget {
  const _LinkGrid({required this.links});

  final List<SchoolBlock> links;

  static const _columns = 4;
  static const _gap = 24.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var start = 0; start < links.length; start += _columns) ...[
          if (start > 0) const SizedBox(height: _gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var k = 0; k < _columns; k++) ...[
                  if (k > 0) const SizedBox(width: _gap),
                  Expanded(
                    child: start + k < links.length
                        ? _Link(block: links[start + k])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// 링크 카드: 큰 QR 코드, 이름, 설명. 누르면 앱 안에서 화면 가득 연다.
class _Link extends StatelessWidget {
  const _Link({required this.block});

  final SchoolBlock block;

  static const _qrBox = 232.0;
  static const _qrSize = 216.0;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final semantic = context.appColors;
    return Semantics(
      button: true,
      label: block.title,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push(
          AppRoutes.schoolWeb(url: block.url, title: block.title),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          decoration: BoxDecoration(
            color: semantic.fill,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // QR은 흰 바탕이어야 휴대폰이 잘 읽는다.
              Container(
                width: _qrBox,
                height: _qrBox,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: QrImageView(
                  data: block.url,
                  size: _qrSize,
                  padding: EdgeInsets.zero,
                  semanticsLabel: '${block.title} QR 코드',
                ),
              ),
              const SizedBox(height: 24),
              GmKeepAllText(
                block.title,
                style: text.titleLarge?.copyWith(
                  fontSize: 30,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (block.body.isNotEmpty) ...[
                const SizedBox(height: 4),
                GmKeepAllText(
                  block.body,
                  style: text.bodySmall?.copyWith(
                    height: 1.3,
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 줄을 바꾼 자리에서 줄을 바꾸고, 한 줄 안에서는 단어 단위로만 줄바꿈한다.
class _Paragraphs extends StatelessWidget {
  const _Paragraphs(this.text, {this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => GmKeepAllText(text, style: style);
}
