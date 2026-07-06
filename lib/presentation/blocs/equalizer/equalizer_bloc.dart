// ignore_for_file: prefer_initializing_formals

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/data/models/equalizer_preset.dart';
import 'package:vyonixmusic/data/services/audio_handler.dart';
import 'package:vyonixmusic/presentation/blocs/equalizer/equalizer_state.dart';

class EqualizerBloc extends Bloc<EqualizerEvent, EqualizerState> {
  EqualizerBloc({required VyonixAudioHandler audioHandler})
      : _audioHandler = audioHandler,
        super(EqualizerState()) {
    on<EqualizerStarted>(_onStarted);
    on<EqualizerPresetSelected>(_onPresetSelected);
    on<EqualizerBandChanged>(_onBandChanged);
  }

  final VyonixAudioHandler _audioHandler;

  Future<void> _onStarted(
    EqualizerStarted event,
    Emitter<EqualizerState> emit,
  ) async {
    await _audioHandler.attachEqualizer();
    emit(state.copyWith(preset: _audioHandler.equalizerService.current));
  }

  Future<void> _onPresetSelected(
    EqualizerPresetSelected event,
    Emitter<EqualizerState> emit,
  ) async {
    emit(state.copyWith(isApplying: true));
    final preset = switch (event.type) {
      EqualizerPresetType.flat => EqualizerPreset.flat(),
      EqualizerPresetType.pop => EqualizerPreset.pop(),
      EqualizerPresetType.rock => EqualizerPreset.rock(),
      EqualizerPresetType.jazz => EqualizerPreset.jazz(),
      EqualizerPresetType.custom => state.preset,
    };
    await _audioHandler.equalizerService.applyPreset(preset);
    emit(state.copyWith(preset: preset, isApplying: false));
  }

  Future<void> _onBandChanged(
    EqualizerBandChanged event,
    Emitter<EqualizerState> emit,
  ) async {
    emit(state.copyWith(isApplying: true));
    await _audioHandler.equalizerService.setBandLevel(event.index, event.level);
    emit(
      state.copyWith(
        preset: _audioHandler.equalizerService.current,
        isApplying: false,
      ),
    );
  }
}
