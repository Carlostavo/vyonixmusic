import 'package:equatable/equatable.dart';

enum EqualizerPresetType { flat, pop, rock, jazz, custom }

class EqualizerBand extends Equatable {
  const EqualizerBand({
    required this.label,
    required this.frequency,
    required this.level,
  });

  final String label;
  final String frequency;
  final int level;

  EqualizerBand copyWith({int? level}) {
    return EqualizerBand(
      label: label,
      frequency: frequency,
      level: level ?? this.level,
    );
  }

  @override
  List<Object?> get props => [label, frequency, level];
}

class EqualizerPreset extends Equatable {
  const EqualizerPreset({
    required this.type,
    required this.name,
    required this.bands,
  });

  final EqualizerPresetType type;
  final String name;
  final List<EqualizerBand> bands;

  static const defaultBands = [
    EqualizerBand(label: 'Bajos', frequency: '60 Hz', level: 50),
    EqualizerBand(label: 'Medios bajos', frequency: '230 Hz', level: 50),
    EqualizerBand(label: 'Medios', frequency: '910 Hz', level: 50),
    EqualizerBand(label: 'Medios altos', frequency: '3.6 kHz', level: 50),
    EqualizerBand(label: 'Agudos', frequency: '14 kHz', level: 50),
  ];

  static EqualizerPreset flat() => const EqualizerPreset(
        type: EqualizerPresetType.flat,
        name: 'Plano',
        bands: defaultBands,
      );

  static EqualizerPreset pop() => const EqualizerPreset(
        type: EqualizerPresetType.pop,
        name: 'Pop',
        bands: [
          EqualizerBand(label: 'Bajos', frequency: '60 Hz', level: 65),
          EqualizerBand(label: 'Medios bajos', frequency: '230 Hz', level: 55),
          EqualizerBand(label: 'Medios', frequency: '910 Hz', level: 45),
          EqualizerBand(label: 'Medios altos', frequency: '3.6 kHz', level: 60),
          EqualizerBand(label: 'Agudos', frequency: '14 kHz', level: 70),
        ],
      );

  static EqualizerPreset rock() => const EqualizerPreset(
        type: EqualizerPresetType.rock,
        name: 'Rock',
        bands: [
          EqualizerBand(label: 'Bajos', frequency: '60 Hz', level: 75),
          EqualizerBand(label: 'Medios bajos', frequency: '230 Hz', level: 60),
          EqualizerBand(label: 'Medios', frequency: '910 Hz', level: 40),
          EqualizerBand(label: 'Medios altos', frequency: '3.6 kHz', level: 65),
          EqualizerBand(label: 'Agudos', frequency: '14 kHz', level: 55),
        ],
      );

  static EqualizerPreset jazz() => const EqualizerPreset(
        type: EqualizerPresetType.jazz,
        name: 'Jazz',
        bands: [
          EqualizerBand(label: 'Bajos', frequency: '60 Hz', level: 55),
          EqualizerBand(label: 'Medios bajos', frequency: '230 Hz', level: 50),
          EqualizerBand(label: 'Medios', frequency: '910 Hz', level: 65),
          EqualizerBand(label: 'Medios altos', frequency: '3.6 kHz', level: 60),
          EqualizerBand(label: 'Agudos', frequency: '14 kHz', level: 45),
        ],
      );

  EqualizerPreset copyWith({
    EqualizerPresetType? type,
    String? name,
    List<EqualizerBand>? bands,
  }) {
    return EqualizerPreset(
      type: type ?? this.type,
      name: name ?? this.name,
      bands: bands ?? this.bands,
    );
  }

  List<int> get bandLevels => bands.map((b) => b.level).toList();

  @override
  List<Object?> get props => [type, name, bands];
}
