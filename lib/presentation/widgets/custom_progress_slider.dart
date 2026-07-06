import 'package:flutter/material.dart';
import 'package:vyonixmusic/core/utils/duration_formatter.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';

class CustomProgressSlider extends StatelessWidget {
  const CustomProgressSlider({
    super.key,
    required this.progress,
    required this.position,
    required this.duration,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final double progress;
  final Duration position;
  final Duration duration;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
              activeTrackColor: scheme.secondary,
              inactiveTrackColor: Colors.white24,
              thumbColor: Colors.white,
              overlayColor: scheme.primary.withValues(alpha: 0.15),
            ),
            child: Slider(
              value: progress.clamp(0.0, 1.0),
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DurationFormatter.format(position),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              Text(
                '-${DurationFormatter.format(duration - position)}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
