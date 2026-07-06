import 'package:flutter/material.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';

class EqualizerSlider extends StatelessWidget {
  const EqualizerSlider({
    super.key,
    required this.label,
    required this.frequency,
    required this.level,
    required this.onChanged,
  });

  final String label;
  final String frequency;
  final int level;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassContainer(
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Column(
          children: [
            Text(
              level.toString(),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.neonCyan,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RotatedBox(
                quarterTurns: 3,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 9),
                    activeTrackColor: AppColors.neonPurple,
                    inactiveTrackColor: AppColors.glassBorder,
                    thumbColor: AppColors.neonCyan,
                  ),
                  child: Slider(
                    value: level.toDouble(),
                    min: 0,
                    max: 100,
                    onChanged: onChanged,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            Text(
              frequency,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}
