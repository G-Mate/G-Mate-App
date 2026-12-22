import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_semantic_colors.dart';
import '../theme/app_tokens.dart';
import 'gm_keep_all_text.dart';

/// 사진 아래쪽에 얹는 설명. 장소 확인과 투어 확인이 같이 쓴다.
///
/// 처음에는 펼쳐져 있다: 윗줄에 "설명"과 오른쪽 [접기], 그 아래 글. 접으면 사진 오른쪽
/// 아래에 [설명 보기] 버튼만 남는다. 사진 위에 올리는 [Stack] 안에 두고,
/// [description]이 비면 아무것도 그리지 않는다.
class GmDescriptionOverlay extends StatefulWidget {
  const GmDescriptionOverlay({super.key, required this.description});

  final String description;

  @override
  State<GmDescriptionOverlay> createState() => _GmDescriptionOverlayState();
}

class _GmDescriptionOverlayState extends State<GmDescriptionOverlay> {
  static const _blur = 8.0;
  static const _buttonHeight = 56.0;

  bool _open = true;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) {
    if (widget.description.isEmpty) return const SizedBox.shrink();
    final text = context.textStyles;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_open)
          Align(
            alignment: Alignment.bottomCenter,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
                child: Container(
                  width: double.infinity,
                  color: AppColors.photoScrim,
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '설명',
                            style: text.titleMedium?.copyWith(
                              color: AppColors.onPhoto,
                              height: 36 / 26,
                            ),
                          ),
                          _OverlayButton(
                            label: '접기',
                            icon: Icons.keyboard_arrow_down_rounded,
                            background: AppColors.photoButton,
                            onPressed: _toggle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      GmKeepAllText(
                        widget.description,
                        style: text.bodyLarge?.copyWith(
                          color: AppColors.onPhoto,
                          fontSize: 30,
                          fontWeight: FontWeight.w500,
                          height: 44 / 30,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          Positioned(
            right: 24,
            bottom: 24,
            child: _OverlayButton(
              label: '설명 보기',
              icon: Icons.keyboard_arrow_up_rounded,
              background: AppColors.photoButtonSolid,
              onPressed: _toggle,
            ),
          ),
      ],
    );
  }
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color background;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          height: _GmDescriptionOverlayState._buttonHeight,
          padding: const EdgeInsets.fromLTRB(22, 0, 18, 0),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: context.textStyles.titleMedium?.copyWith(
                  color: AppColors.onPhoto,
                  fontSize: 24,
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 26, color: AppColors.onPhoto),
            ],
          ),
        ),
      ),
    );
  }
}
