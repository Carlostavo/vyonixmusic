import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:vyonixmusic/core/theme/app_colors.dart';

enum AppThemePreset { vyonix, aurora, ember, ocean, mono, prism, voidEdge, neonBloom }

class AppThemeProfile extends Equatable {
  const AppThemeProfile({
    required this.preset,
    required this.name,
    required this.background,
    required this.surface,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.glassOpacity,
    required this.blurStrength,
    required this.glowStrength,
    required this.useArtworkGradient,
  });

  final AppThemePreset preset;
  final String name;
  final Color background;
  final Color surface;
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final double glassOpacity;
  final double blurStrength;
  final double glowStrength;
  final bool useArtworkGradient;

  LinearGradient get accentGradient => LinearGradient(
        colors: [primary, secondary, tertiary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  LinearGradient get backgroundGradient => LinearGradient(
        colors: [background, surface],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  Color get glassFill => Colors.white.withValues(alpha: glassOpacity);

  Color get glassBorder => Colors.white.withValues(alpha: 0.12 + glassOpacity);

  AppThemeProfile copyWith({
    AppThemePreset? preset,
    String? name,
    Color? background,
    Color? surface,
    Color? primary,
    Color? secondary,
    Color? tertiary,
    double? glassOpacity,
    double? blurStrength,
    double? glowStrength,
    bool? useArtworkGradient,
  }) {
    return AppThemeProfile(
      preset: preset ?? this.preset,
      name: name ?? this.name,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      tertiary: tertiary ?? this.tertiary,
      glassOpacity: glassOpacity ?? this.glassOpacity,
      blurStrength: blurStrength ?? this.blurStrength,
      glowStrength: glowStrength ?? this.glowStrength,
      useArtworkGradient: useArtworkGradient ?? this.useArtworkGradient,
    );
  }

  Map<String, Object> toJson() {
    return {
      'preset': preset.name,
      'name': name,
      'background': background.toARGB32(),
      'surface': surface.toARGB32(),
      'primary': primary.toARGB32(),
      'secondary': secondary.toARGB32(),
      'tertiary': tertiary.toARGB32(),
      'glassOpacity': glassOpacity,
      'blurStrength': blurStrength,
      'glowStrength': glowStrength,
      'useArtworkGradient': useArtworkGradient,
    };
  }

  factory AppThemeProfile.fromJson(Map<String, Object?> json) {
    return AppThemeProfile(
      preset: AppThemePreset.values.firstWhere(
        (preset) => preset.name == json['preset'],
        orElse: () => AppThemePreset.vyonix,
      ),
      name: json['name'] as String? ?? 'Vyonix Neon',
      background: Color(json['background'] as int? ?? AppColors.backgroundDeep.toARGB32()),
      surface: Color(json['surface'] as int? ?? AppColors.backgroundSurface.toARGB32()),
      primary: Color(json['primary'] as int? ?? AppColors.neonPurple.toARGB32()),
      secondary: Color(json['secondary'] as int? ?? AppColors.neonCyan.toARGB32()),
      tertiary: Color(json['tertiary'] as int? ?? AppColors.neonMagenta.toARGB32()),
      glassOpacity: (json['glassOpacity'] as num? ?? 0.1).toDouble(),
      blurStrength: (json['blurStrength'] as num? ?? 18).toDouble(),
      glowStrength: (json['glowStrength'] as num? ?? 1).toDouble(),
      useArtworkGradient: json['useArtworkGradient'] as bool? ?? true,
    );
  }

  static const vyonix = AppThemeProfile(
    preset: AppThemePreset.vyonix,
    name: 'Vyonix Neon',
    background: AppColors.backgroundDeep,
    surface: AppColors.backgroundSurface,
    primary: AppColors.neonPurple,
    secondary: AppColors.neonCyan,
    tertiary: AppColors.neonMagenta,
    glassOpacity: 0.1,
    blurStrength: 18,
    glowStrength: 1,
    useArtworkGradient: true,
  );

  static const presets = [
    vyonix,
    AppThemeProfile(
      preset: AppThemePreset.aurora,
      name: 'Aurora Wave',
      background: Color(0xFF071014),
      surface: Color(0xFF10202B),
      primary: Color(0xFF38F9D7),
      secondary: Color(0xFF43E97B),
      tertiary: Color(0xFF7B61FF),
      glassOpacity: 0.12,
      blurStrength: 22,
      glowStrength: 1.15,
      useArtworkGradient: true,
    ),
    AppThemeProfile(
      preset: AppThemePreset.ember,
      name: 'Ember Club',
      background: Color(0xFF12070B),
      surface: Color(0xFF231018),
      primary: Color(0xFFFF3D77),
      secondary: Color(0xFFFFB86B),
      tertiary: Color(0xFFFF006E),
      glassOpacity: 0.11,
      blurStrength: 20,
      glowStrength: 1.25,
      useArtworkGradient: true,
    ),
    AppThemeProfile(
      preset: AppThemePreset.ocean,
      name: 'Deep Ocean',
      background: Color(0xFF06111F),
      surface: Color(0xFF0D1E31),
      primary: Color(0xFF00D4FF),
      secondary: Color(0xFF4D96FF),
      tertiary: Color(0xFF9B5CFF),
      glassOpacity: 0.09,
      blurStrength: 18,
      glowStrength: 0.9,
      useArtworkGradient: true,
    ),
    AppThemeProfile(
      preset: AppThemePreset.mono,
      name: 'Mono Luxe',
      background: Color(0xFF09090D),
      surface: Color(0xFF17171F),
      primary: Color(0xFFF7F7FF),
      secondary: Color(0xFF8C93A8),
      tertiary: Color(0xFF5A6174),
      glassOpacity: 0.08,
      blurStrength: 16,
      glowStrength: 0.55,
      useArtworkGradient: false,
    ),
    AppThemeProfile(
      preset: AppThemePreset.prism,
      name: 'Prism Pulse',
      background: Color(0xFF061018),
      surface: Color(0xFF0D1B2A),
      primary: Color(0xFF8A5CFF),
      secondary: Color(0xFF00E5FF),
      tertiary: Color(0xFFFF5D8F),
      glassOpacity: 0.13,
      blurStrength: 24,
      glowStrength: 1.35,
      useArtworkGradient: true,
    ),
    AppThemeProfile(
      preset: AppThemePreset.voidEdge,
      name: 'Void Edge',
      background: Color(0xFF04040A),
      surface: Color(0xFF11111B),
      primary: Color(0xFF6C63FF),
      secondary: Color(0xFF12D5FF),
      tertiary: Color(0xFFB517FF),
      glassOpacity: 0.08,
      blurStrength: 20,
      glowStrength: 1.5,
      useArtworkGradient: false,
    ),
    AppThemeProfile(
      preset: AppThemePreset.neonBloom,
      name: 'Neon Bloom',
      background: Color(0xFF0B0712),
      surface: Color(0xFF181024),
      primary: Color(0xFF00F5D4),
      secondary: Color(0xFFFF4D9D),
      tertiary: Color(0xFFFFB703),
      glassOpacity: 0.14,
      blurStrength: 26,
      glowStrength: 1.45,
      useArtworkGradient: true,
    ),
  ];

  @override
  List<Object?> get props => [
        preset,
        name,
        background,
        surface,
        primary,
        secondary,
        tertiary,
        glassOpacity,
        blurStrength,
        glowStrength,
        useArtworkGradient,
      ];
}
