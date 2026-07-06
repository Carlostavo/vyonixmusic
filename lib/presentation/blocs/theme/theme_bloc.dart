// ignore_for_file: prefer_initializing_formals

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/models/app_theme_profile.dart';
import 'package:vyonixmusic/data/repositories/theme_repository.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_state.dart';

class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  ThemeBloc({required ThemeRepository themeRepository})
      : _themeRepository = themeRepository,
        super(const ThemeState()) {
    on<ThemeStarted>(_onStarted);
    on<ThemePresetSelected>(_onPresetSelected);
    on<ThemeAccentChanged>(_onAccentChanged);
    on<ThemeGlassChanged>(_onGlassChanged);
    on<ThemeArtworkGradientToggled>(_onArtworkGradientToggled);
  }

  final ThemeRepository _themeRepository;

  Future<void> _onStarted(
    ThemeStarted event,
    Emitter<ThemeState> emit,
  ) async {
    final profile = await _themeRepository.loadTheme();
    emit(state.copyWith(status: ThemeStatus.ready, profile: profile));
  }

  Future<void> _onPresetSelected(
    ThemePresetSelected event,
    Emitter<ThemeState> emit,
  ) async {
    await _save(event.profile, emit);
  }

  Future<void> _onAccentChanged(
    ThemeAccentChanged event,
    Emitter<ThemeState> emit,
  ) async {
    await _save(
      state.profile.copyWith(
        preset: AppThemePreset.vyonix,
        name: 'Personalizado',
        primary: event.primary,
        secondary: event.secondary,
        tertiary: event.tertiary,
      ),
      emit,
    );
  }

  Future<void> _onGlassChanged(
    ThemeGlassChanged event,
    Emitter<ThemeState> emit,
  ) async {
    await _save(
      state.profile.copyWith(
        preset: AppThemePreset.vyonix,
        name: 'Personalizado',
        glassOpacity: event.opacity,
        blurStrength: event.blur,
        glowStrength: event.glow,
      ),
      emit,
    );
  }

  Future<void> _onArtworkGradientToggled(
    ThemeArtworkGradientToggled event,
    Emitter<ThemeState> emit,
  ) async {
    await _save(
      state.profile.copyWith(useArtworkGradient: event.enabled),
      emit,
    );
  }

  Future<void> _save(
    AppThemeProfile profile,
    Emitter<ThemeState> emit,
  ) async {
    emit(state.copyWith(status: ThemeStatus.saving, profile: profile));
    await _themeRepository.saveTheme(profile);
    emit(state.copyWith(status: ThemeStatus.ready, profile: profile));
  }
}
