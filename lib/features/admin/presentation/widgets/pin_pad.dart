import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';

/// PIN 입력 칸 + 안내 글 + 숫자 키패드. PIN 입력과 PIN 변경 화면이 같이 쓴다.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.length,
    required this.entered,
    required this.onDigit,
    required this.onBackspace,
    this.message,
  });

  /// PIN 자릿수.
  final int length;

  /// 지금까지 넣은 자릿수.
  final int entered;

  /// 칸 아래 빨간 안내 글. 없어도 자리는 차지해 키패드가 움직이지 않는다.
  final String? message;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  static const _keyWidth = 136.0;
  static const _keyHeight = 96.0;
  static const _keyGap = 12.0;
  static const _keypadWidth = _keyWidth * 3 + _keyGap * 2;
  static const _dotSize = 20.0;
  static const _dotGap = 28.0;
  static const _backspace = '⌫';

  static const _keys = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '',
    '0',
    _backspace,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    final semantic = context.appColors;

    return SizedBox(
      width: _keypadWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 입력 표시: 넣은 자리는 꽉 찬 점, 남은 자리는 테두리만 있는 점.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < length; i++) ...[
                if (i > 0) const SizedBox(width: _dotGap),
                Container(
                  width: _dotSize,
                  height: _dotSize,
                  decoration: BoxDecoration(
                    color: i < entered ? colors.onSurface : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: i < entered
                          ? colors.onSurface
                          : semantic.textDisabled,
                      width: 2,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            message ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: semantic.danger),
          ),
          const SizedBox(height: AppSpacing.md),
          for (var row = 0; row < 4; row++) ...[
            if (row > 0) const SizedBox(height: _keyGap),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final k in _keys.sublist(row * 3, row * 3 + 3))
                  SizedBox(
                    width: _keyWidth,
                    height: _keyHeight,
                    child: k.isEmpty
                        ? null
                        : Material(
                            color: semantic.fill,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: k == _backspace
                                  ? onBackspace
                                  : () => onDigit(k),
                              child: Center(
                                child: k == _backspace
                                    ? Icon(
                                        Icons.backspace_outlined,
                                        size: 36,
                                        color: colors.onSurface,
                                        semanticLabel: '지우기',
                                      )
                                    : Text(
                                        k,
                                        style: text.headlineMedium?.copyWith(
                                          fontSize: 40,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
