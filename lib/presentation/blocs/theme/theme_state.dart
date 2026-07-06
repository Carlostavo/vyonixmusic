import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:vyonixmusic/data/models/app_theme_profile.dart';

enum ThemeStatus { initial, ready, saving }

class ThemeState extends Equatable {
  const ThemeState({
    this.status = ThemeStatus.initial,
    this.profile = AppThemeProfile.vyonix,
  });

  final ThemeStatus status;
  final AppThemeProfile profile;

  ThemeState copyWith({
    ThemeStatus? status,
    AppThemeProfile? profile,
  }) {
    return ThemeState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
    );
  }

  @override
  List<Object?> get props => [status, profile];
}

abstract class ThemeEvent extends Equatable {
  const ThemeEvent();

  @override
  List<Object?> get props => [];
}

class ThemeStarted extends ThemeEvent {
  const ThemeStarted();
}

class ThemePresetSelected extends ThemeEvent {
  const ThemePresetSelected(this.profile);

  final AppThemeProfile profile;

  @override
  List<Object?> get props => [profile];
}

class ThemeAccentChanged extends ThemeEvent {
  const ThemeAccentChanged({
    this.primary,
    this.secondary,
    this.tertiary,
  });

  final Color? primary;
  final Color? secondary;
  final Color? tertiary;

  @override
  List<Object?> get props => [primary, secondary, tertiary];
}

class ThemeGlassChanged extends ThemeEvent {
  const ThemeGlassChanged({
    this.opacity,
    this.blur,
    this.glow,
  });

  final double? opacity;
  final double? blur;
  final double? glow;

  @override
  List<Object?> get props => [opacity, blur, glow];
}

class ThemeArtworkGradientToggled extends ThemeEvent {
  const ThemeArtworkGradientToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}
