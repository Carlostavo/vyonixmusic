import 'package:equatable/equatable.dart';
import 'package:vyonixmusic/data/models/equalizer_preset.dart';

class EqualizerState extends Equatable {
  EqualizerState({
    EqualizerPreset? preset,
    this.isApplying = false,
  }) : preset = preset ?? EqualizerPreset.flat();

  final EqualizerPreset preset;
  final bool isApplying;

  EqualizerState copyWith({
    EqualizerPreset? preset,
    bool? isApplying,
  }) {
    return EqualizerState(
      preset: preset ?? this.preset,
      isApplying: isApplying ?? this.isApplying,
    );
  }

  @override
  List<Object?> get props => [preset, isApplying];
}

abstract class EqualizerEvent extends Equatable {
  const EqualizerEvent();

  @override
  List<Object?> get props => [];
}

class EqualizerStarted extends EqualizerEvent {
  const EqualizerStarted();
}

class EqualizerPresetSelected extends EqualizerEvent {
  const EqualizerPresetSelected(this.type);

  final EqualizerPresetType type;

  @override
  List<Object?> get props => [type];
}

class EqualizerBandChanged extends EqualizerEvent {
  const EqualizerBandChanged(this.index, this.level);

  final int index;
  final int level;

  @override
  List<Object?> get props => [index, level];
}
