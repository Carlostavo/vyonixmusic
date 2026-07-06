import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/models/playback_mode.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';

class PlayerControls extends StatelessWidget {
  const PlayerControls({
    super.key,
    required this.isPlaying,
    required this.shuffleEnabled,
    required this.repeatMode,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onToggleShuffle,
    required this.onCycleRepeat,
  });

  final bool isPlaying;
  final bool shuffleEnabled;
  final PlaybackRepeatMode repeatMode;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToggleShuffle;
  final VoidCallback onCycleRepeat;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _ModeButton(
          icon: Icons.shuffle_rounded,
          label: 'Aleatorio',
          emphasized: true,
          active: shuffleEnabled,
          onTap: onToggleShuffle,
        ),
        _CircleButton(
          icon: Icons.skip_previous_rounded,
          size: 52,
          onTap: onPrevious,
        ),
        _PlayPauseButton(isPlaying: isPlaying, onTap: onPlayPause),
        _CircleButton(
          icon: Icons.skip_next_rounded,
          size: 52,
          onTap: onNext,
        ),
        _ModeButton(
          icon: _repeatIcon,
          label: 'Repetir',
          active: repeatMode != PlaybackRepeatMode.off,
          onTap: onCycleRepeat,
        ),
      ],
    );
  }

  IconData get _repeatIcon {
    return switch (repeatMode) {
      PlaybackRepeatMode.off => Icons.repeat_rounded,
      PlaybackRepeatMode.all => Icons.repeat_rounded,
      PlaybackRepeatMode.one => Icons.repeat_one_rounded,
    };
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.isPlaying, required this.onTap});

  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ThemeBloc>().state.profile;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: profile.accentGradient,
          boxShadow: [
            BoxShadow(
              color: profile.primary.withValues(
                alpha: 0.45 * profile.glowStrength,
              ),
              blurRadius: 28 * profile.glowStrength,
              spreadRadius: 2,
            ),
            BoxShadow(
              color: profile.secondary.withValues(
                alpha: 0.25 * profile.glowStrength,
              ),
              blurRadius: 18 * profile.glowStrength,
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            key: ValueKey(isPlaying),
            color: Colors.white,
            size: 38,
          ),
        ),
      )
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(
            begin: const Offset(1, 1),
            end: const Offset(1.04, 1.04),
            duration: 1800.ms,
            curve: Curves.easeInOut,
          ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.size = 48,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ThemeBloc>().state.profile;

    return Material(
      color: profile.glassFill,
      shape: CircleBorder(
        side: BorderSide(color: profile.glassBorder),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: Colors.white, size: size * 0.5),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ThemeBloc>().state.profile;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: active
            ? LinearGradient(
                colors: [
                  profile.secondary.withValues(alpha: 0.4),
                  profile.primary.withValues(alpha: 0.24),
                ],
              )
            : null,
        border: Border.all(
          color: active
              ? profile.secondary.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: [
          if (active)
            BoxShadow(
              color: profile.secondary.withValues(alpha: 0.36),
              blurRadius: emphasized ? 20 : 16,
              spreadRadius: emphasized ? 1 : 0,
            ),
        ],
      ),
      child: Material(
        color: active ? Colors.transparent : Colors.white.withValues(alpha: 0.04),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                icon,
                size: 23,
                color: active ? Colors.white : Colors.white38,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
