import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';
import 'package:vyonixmusic/data/models/equalizer_preset.dart';
import 'package:vyonixmusic/presentation/blocs/equalizer/equalizer_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/equalizer/equalizer_state.dart';
import 'package:vyonixmusic/presentation/widgets/equalizer_slider.dart';
import 'package:vyonixmusic/presentation/widgets/glass_container.dart';

class EqualizerScreen extends StatefulWidget {
  const EqualizerScreen({super.key});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen> {
  @override
  void initState() {
    super.initState();
    context.read<EqualizerBloc>().add(const EqualizerStarted());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Ecualizador'),
        backgroundColor: Colors.transparent,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.backgroundDeep, AppColors.backgroundSurface],
          ),
        ),
        child: SafeArea(
          child: BlocBuilder<EqualizerBloc, EqualizerState>(
            builder: (context, state) {
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    sliver: SliverToBoxAdapter(
                      child: _EqualizerHero(
                        presetName: state.preset.name,
                        isApplying: state.isApplying,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    sliver: SliverToBoxAdapter(
                      child: _PresetStrip(
                        current: state.preset.type,
                        onSelected: (type) => context
                            .read<EqualizerBloc>()
                            .add(EqualizerPresetSelected(type)),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    sliver: SliverToBoxAdapter(
                      child: _BandsHeader(
                        left: 'Bandas',
                        right: '0-100',
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: SizedBox(
                        height: 270,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < state.preset.bands.length; i++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: i == state.preset.bands.length - 1
                                        ? 0
                                        : 8,
                                  ),
                                  child: EqualizerSlider(
                                    label: state.preset.bands[i].label,
                                    frequency: state.preset.bands[i].frequency,
                                    level: state.preset.bands[i].level,
                                    onChanged: (value) => context
                                        .read<EqualizerBloc>()
                                        .add(
                                          EqualizerBandChanged(
                                            i,
                                            value.round(),
                                          ),
                                        ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverToBoxAdapter(
                      child: GlassContainer(
                        borderRadius: 18,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              color: AppColors.neonCyan.withValues(alpha: 0.92),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Compacto y preciso. Ajustes nativos en Android; en iOS se preserva la curva visual.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EqualizerHero extends StatelessWidget {
  const _EqualizerHero({
    required this.presetName,
    required this.isApplying,
  });

  final String presetName;
  final bool isApplying;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      gradient: LinearGradient(
        colors: [
          AppColors.neonPurple.withValues(alpha: 0.2),
          AppColors.backgroundSurface.withValues(alpha: 0.82),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: AppColors.neonAccent,
            ),
            child: const Icon(Icons.graphic_eq_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  presetName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Preajustes y bandas finas en una vista compacta.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          if (isApplying)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }
}

class _PresetStrip extends StatelessWidget {
  const _PresetStrip({
    required this.current,
    required this.onSelected,
  });

  final EqualizerPresetType current;
  final ValueChanged<EqualizerPresetType> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _PresetChip(
          label: 'Plano',
          selected: current == EqualizerPresetType.flat,
          onTap: () => onSelected(EqualizerPresetType.flat),
        ),
        _PresetChip(
          label: 'Pop',
          selected: current == EqualizerPresetType.pop,
          onTap: () => onSelected(EqualizerPresetType.pop),
        ),
        _PresetChip(
          label: 'Rock',
          selected: current == EqualizerPresetType.rock,
          onTap: () => onSelected(EqualizerPresetType.rock),
        ),
        _PresetChip(
          label: 'Jazz',
          selected: current == EqualizerPresetType.jazz,
          onTap: () => onSelected(EqualizerPresetType.jazz),
        ),
      ],
    );
  }
}

class _BandsHeader extends StatelessWidget {
  const _BandsHeader({
    required this.left,
    required this.right,
  });

  final String left;
  final String right;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(left, style: Theme.of(context).textTheme.titleLarge),
        const Spacer(),
        Text(
          right,
          style: Theme.of(context).textTheme.labelMedium,
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.neonPurple.withValues(alpha: 0.5)
          : AppColors.glassFill,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? AppColors.neonCyan.withValues(alpha: 0.6)
                  : AppColors.glassBorder,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 14,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
          ),
        ),
      ),
    );
  }
}
