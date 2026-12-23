import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';
import '../../../../core/robot/robot_speed.dart';

/// 이동 속도를 0.1 m/s씩 올리고 내리는 [− 0.7 m/s +] 칸.
///
/// 끝 값(0.1, 1.5)에 닿으면 그쪽 버튼을 흐리게 하고 누를 수 없게 한다.
class SpeedStepper extends StatelessWidget {
  const SpeedStepper({
    super.key,
    required this.tenths,
    required this.onChanged,
  });

  /// 지금 값. 0.1 m/s 단위 정수(7 = 0.7 m/s).
  final int tenths;
  final ValueChanged<int> onChanged;

  static const buttonSize = 64.0;
  static const valueWidth = 124.0;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Semantics(
      container: true,
      label: '이동 속도 수치',
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: semantic.fill,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepButton(
              icon: Icons.remove_rounded,
              label: '0.1 느리게',
              enabled: tenths > GoToSpeed.min,
              onPressed: () => onChanged(tenths - 1),
            ),
            SizedBox(
              width: valueWidth,
              child: Semantics(
                liveRegion: true,
                label: '${GoToSpeed.text(tenths)} m/s',
                excludeSemantics: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        GoToSpeed.text(tenths),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 28,
                          height: 36 / 28,
                          fontWeight: FontWeight.w600,
                          color: context.colors.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'm/s',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          color: semantic.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _StepButton(
              icon: Icons.add_rounded,
              label: '0.1 빠르게',
              enabled: tenths < GoToSpeed.max,
              onPressed: () => onChanged(tenths + 1),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onPressed : null,
          child: SizedBox(
            width: SpeedStepper.buttonSize,
            height: SpeedStepper.buttonSize,
            child: Icon(icon, size: 28, color: context.colors.onSurface),
          ),
        ),
      ),
    );
  }
}
