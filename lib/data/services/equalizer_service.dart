import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyonixmusic/data/models/equalizer_preset.dart';

class EqualizerService {
  // ignore: prefer_initializing_formals
  EqualizerService({SharedPreferences? prefs}) : _prefs = prefs;

  static const _channel = MethodChannel('com.example.vyonixmusic/equalizer');
  static const _presetKey = 'equalizer_preset';
  static const _bandsKey = 'equalizer_bands';

  SharedPreferences? _prefs;
  EqualizerPreset _current = EqualizerPreset.flat();
  bool _attached = false;

  EqualizerPreset get current => _current;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _loadSaved();
  }

  Future<void> _loadSaved() async {
    final bandsJson = _prefs?.getString(_bandsKey);
    if (bandsJson != null) {
      try {
        final list = (bandsJson.split(',')).map(int.parse).toList();
        if (list.length == EqualizerPreset.defaultBands.length) {
          final bands = List.generate(
            list.length,
            (i) => EqualizerPreset.defaultBands[i].copyWith(level: list[i]),
          );
          _current = EqualizerPreset(
            type: EqualizerPresetType.custom,
            name: 'Personalizado',
            bands: bands,
          );
        }
      } catch (_) {}
    }
  }

  Future<void> attachToSession(int sessionId) async {
    if (!Platform.isAndroid || sessionId == 0) return;
    try {
      await _channel.invokeMethod('attachEqualizer', {'sessionId': sessionId});
      _attached = true;
      await applyPreset(_current);
    } catch (_) {
      _attached = false;
    }
  }

  Future<void> applyPreset(EqualizerPreset preset) async {
    _current = preset;
    await _prefs?.setString(_presetKey, preset.type.name);
    await _prefs?.setString(_bandsKey, preset.bandLevels.join(','));

    if (!_attached || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('setBandLevels', {
        'levels': preset.bandLevels,
      });
    } catch (_) {}
  }

  Future<void> setBandLevel(int index, int level) async {
    final bands = List<EqualizerBand>.from(_current.bands);
    if (index < 0 || index >= bands.length) return;
    bands[index] = bands[index].copyWith(level: level);
    await applyPreset(
      _current.copyWith(
        type: EqualizerPresetType.custom,
        name: 'Personalizado',
        bands: bands,
      ),
    );
  }

  Future<void> release() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('releaseEqualizer');
    } catch (_) {}
    _attached = false;
  }
}
