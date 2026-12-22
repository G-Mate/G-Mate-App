import 'package:flutter/widgets.dart';

/// 한국어 문장을 단어(띄어쓰기) 단위로만 줄바꿈한다. 줄바꿈 문자(\n)는 그대로 지킨다.
///
/// Flutter 기본 줄바꿈은 글자 단위라 '교실입니/다.'처럼 단어 중간이 끊긴다.
class GmKeepAllText extends StatelessWidget {
  const GmKeepAllText(
    this.text, {
    super.key,
    this.style,
    this.alignment = WrapAlignment.start,
  });

  final String text;
  final TextStyle? style;

  /// 줄 안에서 단어를 어느 쪽으로 붙일지.
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    return Semantics(
      label: text.replaceAll('\n', ' '),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: alignment == WrapAlignment.center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Wrap(
              alignment: alignment,
              children: [
                for (final word in line.trim().split(' '))
                  Text('$word ', style: style),
              ],
            ),
        ],
      ),
    );
  }
}
