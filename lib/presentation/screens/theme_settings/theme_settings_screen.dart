import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/models/app_theme_profile.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_state.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';

class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  static const _swatches = [
    Color(0xFF9D4EDD),
    Color(0xFF00F5D4),
    Color(0xFFFF006E),
    Color(0xFF38F9D7),
    Color(0xFF43E97B),
    Color(0xFFFFB86B),
    Color(0xFF00D4FF),
    Color(0xFF4D96FF),
    Color(0xFFF7F7FF),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, state) {
        final profile = state.profile;

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: const Text('Temas'),
            backgroundColor: Colors.transparent,
          ),
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            decoration: BoxDecoration(gradient: profile.backgroundGradient),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _ThemePreview(profile: profile),
                  const SizedBox(height: 18),
                  Text('Presets premium', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 156,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: AppThemeProfile.presets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final preset = AppThemeProfile.presets[index];
                        return _PresetCard(
                          preset: preset,
                          selected: preset.name == profile.name &&
                              preset.primary == profile.primary,
                          onTap: () => context
                              .read<ThemeBloc>()
                              .add(ThemePresetSelected(preset)),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Acentos personalizados', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _AccentPicker(
                    title: 'Primario',
                    selected: profile.primary,
                    onColorSelected: (color) => context
                        .read<ThemeBloc>()
                        .add(ThemeAccentChanged(primary: color)),
                  ),
                  _AccentPicker(
                    title: 'Secundario',
                    selected: profile.secondary,
                    onColorSelected: (color) => context
                        .read<ThemeBloc>()
                        .add(ThemeAccentChanged(secondary: color)),
                  ),
                  _AccentPicker(
                    title: 'Terciario',
                    selected: profile.tertiary,
                    onColorSelected: (color) => context
                        .read<ThemeBloc>()
                        .add(ThemeAccentChanged(tertiary: color)),
                  ),
                  const SizedBox(height: 18),
                  _AdvancedSlider(
                    label: 'Cristal',
                    value: profile.glassOpacity,
                    min: 0.04,
                    max: 0.2,
                    onChanged: (value) => context
                        .read<ThemeBloc>()
                        .add(ThemeGlassChanged(opacity: value)),
                  ),
                  _AdvancedSlider(
                    label: 'Desenfoque',
                    value: profile.blurStrength,
                    min: 8,
                    max: 32,
                    onChanged: (value) => context
                        .read<ThemeBloc>()
                        .add(ThemeGlassChanged(blur: value)),
                  ),
                  _AdvancedSlider(
                    label: 'Brillo neón',
                    value: profile.glowStrength,
                    min: 0.35,
                    max: 1.6,
                    onChanged: (value) => context
                        .read<ThemeBloc>()
                        .add(ThemeGlassChanged(glow: value)),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    value: profile.useArtworkGradient,
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: profile.secondary,
                    title: Text(
                      'Fondo dinámico por carátula',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      'El reproductor toma colores de la portada cuando existen.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    onChanged: (enabled) => context
                        .read<ThemeBloc>()
                        .add(ThemeArtworkGradientToggled(enabled)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.profile});

  final AppThemeProfile profile;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 24,
      padding: const EdgeInsets.all(22),
      gradient: LinearGradient(
        colors: [
          profile.primary.withValues(alpha: 0.3),
          profile.surface.withValues(alpha: 0.8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: profile.accentGradient,
                  boxShadow: [
                    BoxShadow(
                      color: profile.primary.withValues(
                        alpha: 0.32 * profile.glowStrength,
                      ),
                      blurRadius: 36,
                    ),
                  ],
                ),
                child: const Icon(Icons.graphic_eq_rounded, size: 38),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.name, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 6),
                    Text(
                      'Glassmorfismo, acentos y comportamiento visual activos.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _MiniSwatch(color: profile.primary),
              const SizedBox(width: 10),
              _MiniSwatch(color: profile.secondary),
              const SizedBox(width: 10),
              _MiniSwatch(color: profile.tertiary),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: 1,
            minHeight: 8,
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            valueColor: AlwaysStoppedAnimation<Color>(profile.secondary),
            borderRadius: BorderRadius.circular(999),
          ),
        ],
      ),
    );
  }
}

class _MiniSwatch extends StatelessWidget {
  const _MiniSwatch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.32),
            blurRadius: 10,
          ),
        ],
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AppThemeProfile preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 148,
      child: GlassContainer(
        borderRadius: 20,
        padding: const EdgeInsets.all(12),
        onTap: onTap,
        gradient: LinearGradient(
          colors: [
            preset.primary.withValues(alpha: selected ? 0.28 : 0.14),
            preset.surface.withValues(alpha: 0.78),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (final color in [preset.primary, preset.secondary, preset.tertiary])
                  Container(
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              preset.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? preset.secondary : Colors.white54,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _AccentPicker extends StatelessWidget {
  const _AccentPicker({
    required this.title,
    required this.selected,
    required this.onColorSelected,
  });

  final String title;
  final Color selected;
  final ValueChanged<Color> onColorSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final color in ThemeSettingsScreen._swatches)
                _ColorDot(
                  color: color,
                  selected: color == selected,
                  onTap: () => onColorSelected(color),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.white : Colors.white24,
            width: selected ? 3 : 1,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: color.withValues(alpha: 0.45),
                blurRadius: 18,
              ),
          ],
        ),
      ),
    );
  }
}

class _AdvancedSlider extends StatelessWidget {
  const _AdvancedSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 18,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Text(label, style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text(value.toStringAsFixed(2), style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
