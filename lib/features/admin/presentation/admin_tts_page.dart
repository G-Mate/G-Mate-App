import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system.dart';
import '../../speech/domain/speech_settings.dart';
import 'bloc/admin_tts_cubit.dart';
import 'bloc/admin_tts_state.dart';

/// 관리 모드 - 음성 설정. 로봇이 안내 멘트를 읽는 목소리를 고른다.
/// 왼쪽에 값(목소리·속도·높낮이·음량), 오른쪽에 바꾼 값으로 들어 보는 칸이 있다.
class AdminTtsPage extends StatefulWidget {
  const AdminTtsPage({super.key});

  @override
  State<AdminTtsPage> createState() => _AdminTtsPageState();
}

class _AdminTtsPageState extends State<AdminTtsPage> {
  static const _sample = '안녕하세요. 저는 학교 안내 로봇 지메이트예요. 가고 싶은 곳을 알려 주세요.';

  /// 슬라이더 칸 수: 속도는 0.1배, 높낮이·음량은 1씩.
  static const _speedDivisions = 15;

  static const _leftWidth = 560.0;
  static const _columnGap = 64.0;

  final _sampleText = TextEditingController(text: _sample);

  @override
  void dispose() {
    _sampleText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final text = context.textStyles;
    final cubit = context.read<AdminTtsCubit>();

    return BlocConsumer<AdminTtsCubit, AdminTtsState>(
      listenWhen: (prev, next) => prev.saveCount != next.saveCount,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('음성 설정을 저장했어요'))),
      builder: (context, state) {
        final s = state.settings;
        return GmHeaderScreen(
          title: '음성 설정',
          onBack: () => context.pop(),
          actions: [
            TextButton(
              onPressed: cubit.reset,
              style: TextButton.styleFrom(
                foregroundColor: semantic.textSecondary,
                minimumSize: const Size(0, AppSize.buttonSmall),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                textStyle: text.labelSmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              child: const Text('기본값으로'),
            ),
            SizedBox(
              width: 120,
              child: GmButton(
                label: '저장',
                size: GmButtonSize.small,
                expanded: true,
                onPressed: state.isLoading ? null : cubit.save,
              ),
            ),
          ],
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.panelPadding),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: _leftWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('목소리', style: _heading(context)),
                        const SizedBox(height: 20),
                        _VoiceSegment(
                          options: [
                            for (final g in VoiceGender.values) (g.label, g),
                          ],
                          value: s.gender,
                          onChanged: (g) => cubit.change(s.copyWith(gender: g)),
                        ),
                        _VoiceSlider(
                          label: '말하기 속도',
                          value: s.speed,
                          min: SpeechSettings.minSpeed,
                          max: SpeechSettings.maxSpeed,
                          divisions: _speedDivisions,
                          display: '${s.speed.toStringAsFixed(1)}배',
                          onChanged: (v) => cubit.change(
                            s.copyWith(
                              speed: double.parse(v.toStringAsFixed(1)),
                            ),
                          ),
                        ),
                        _VoiceSlider(
                          label: '높낮이',
                          value: s.pitch.toDouble(),
                          min: SpeechSettings.minPitch.toDouble(),
                          max: SpeechSettings.maxPitch.toDouble(),
                          divisions:
                              SpeechSettings.maxPitch - SpeechSettings.minPitch,
                          display: s.pitch == 0
                              ? '기본'
                              : '${s.pitch > 0 ? '+' : ''}${s.pitch}',
                          onChanged: (v) =>
                              cubit.change(s.copyWith(pitch: v.round())),
                        ),
                        _VoiceSlider(
                          label: '음량',
                          value: s.volume.toDouble(),
                          min: SpeechSettings.minVolume.toDouble(),
                          max: SpeechSettings.maxVolume.toDouble(),
                          divisions:
                              SpeechSettings.maxVolume -
                              SpeechSettings.minVolume,
                          display: '${s.volume}',
                          onChanged: (v) =>
                              cubit.change(s.copyWith(volume: v.round())),
                        ),
                        _VoiceSlider(
                          label: '명령 기다리는 시간',
                          value: s.commandWait.inSeconds.toDouble(),
                          min: SpeechSettings.minCommandWait.inSeconds
                              .toDouble(),
                          max: SpeechSettings.maxCommandWait.inSeconds
                              .toDouble(),
                          divisions:
                              SpeechSettings.maxCommandWait.inSeconds -
                              SpeechSettings.minCommandWait.inSeconds,
                          display: '${s.commandWait.inSeconds}초',
                          onChanged: (v) => cubit.change(
                            s.copyWith(
                              commandWait: Duration(seconds: v.round()),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: _columnGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('미리 듣기', style: _heading(context)),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _sampleText,
                          minLines: 5,
                          maxLines: 5,
                          style: text.bodySmall?.copyWith(
                            fontSize: 20,
                            height: 32 / 20,
                          ),
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.all(16),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: semantic.line,
                                width: 2,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        GmButton(
                          label: '이 설정으로 듣기',
                          size: GmButtonSize.small,
                          variant: GmButtonVariant.secondary,
                          onPressed: () => cubit.preview(_sampleText.text),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  TextStyle? _heading(BuildContext context) => context.textStyles.titleLarge
      ?.copyWith(fontWeight: FontWeight.w500, height: 32 / 28);
}

/// 목소리 고르기: 두 칸 세그먼트(52). 고른 칸만 한 톤 밝은 면이 된다.
class _VoiceSegment extends StatelessWidget {
  const _VoiceSegment({
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<(String, VoiceGender)> options;
  final VoiceGender value;
  final ValueChanged<VoiceGender> onChanged;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final text = context.textStyles;
    return Semantics(
      container: true,
      label: '목소리',
      child: Container(
        decoration: BoxDecoration(
          color: semantic.fill,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            for (final (label, v) in options)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: v == value,
                  label: label,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(v),
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: v == value ? semantic.fillStrong : null,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        label,
                        style: text.labelSmall?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: v == value
                              ? context.colors.onSurface
                              : semantic.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 이름과 현재 값이 한 줄에 있고, 아래에 가는 슬라이더가 있다.
class _VoiceSlider extends StatelessWidget {
  const _VoiceSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.display,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String display;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final text = context.textStyles;
    final onSurface = context.colors.onSurface;
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: text.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                  height: 28 / 22,
                ),
              ),
              Text(
                display,
                style: text.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                  height: 28 / 22,
                  color: semantic.textSecondary,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: onSurface,
              inactiveTrackColor: semantic.fillStrong,
              thumbColor: Colors.white,
              overlayColor: onSurface.withValues(alpha: 0.12),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
              trackShape: const _FullWidthTrackShape(),
              tickMarkShape: SliderTickMarkShape.noTickMark,
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              semanticFormatterCallback: (_) => '$label $display',
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// 막대가 글 왼쪽 끝부터 오른쪽 끝까지 닿는 슬라이더 막대 (기본은 좌우로 24씩 들어간다).
class _FullWidthTrackShape extends RoundedRectSliderTrackShape {
  const _FullWidthTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final height = sliderTheme.trackHeight ?? 4;
    final top = offset.dy + (parentBox.size.height - height) / 2;
    return Rect.fromLTWH(offset.dx, top, parentBox.size.width, height);
  }
}
