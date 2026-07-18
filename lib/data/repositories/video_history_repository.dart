import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class VideoHistoryRepository {
  static const _positionsKey = 'video_playback_positions_v1';
  static const _recentKey = 'recent_video_ids_v1';
  static const _speedKey = 'video_playback_speed';
  static const _repeatKey = 'video_repeat_mode';

  Future<Duration> positionFor(String assetId) async {
    final positions = await _readPositions();
    return Duration(milliseconds: positions[assetId] ?? 0);
  }

  Future<Map<String, Duration>> positionsFor(Iterable<String> assetIds) async {
    final positions = await _readPositions();
    return {
      for (final id in assetIds) id: Duration(milliseconds: positions[id] ?? 0),
    };
  }

  Future<void> saveProgress(
    String assetId,
    Duration position,
    Duration duration,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final positions = await _readPositions();
    final isFinished =
        duration > Duration.zero &&
        duration - position <= const Duration(seconds: 5);
    if (isFinished || position < const Duration(seconds: 2)) {
      positions.remove(assetId);
    } else {
      positions[assetId] = position.inMilliseconds;
    }
    await prefs.setString(_positionsKey, jsonEncode(positions));
  }

  Future<void> markPlayed(String assetId) async {
    final prefs = await SharedPreferences.getInstance();
    final recent = prefs.getStringList(_recentKey) ?? <String>[];
    recent
      ..remove(assetId)
      ..insert(0, assetId);
    if (recent.length > 50) recent.removeRange(50, recent.length);
    await prefs.setStringList(_recentKey, recent);
  }

  Future<double> getSpeed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_speedKey) ?? 1.0;
  }

  Future<void> saveSpeed(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_speedKey, value);
  }

  Future<int> getRepeatMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_repeatKey) ?? 0;
  }

  Future<void> saveRepeatMode(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_repeatKey, value);
  }

  Future<Map<String, int>> _readPositions() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_positionsKey);
    if (encoded == null || encoded.isEmpty) return <String, int>{};
    try {
      final decoded = jsonDecode(encoded) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(key, (value as num).toInt()));
    } catch (_) {
      return <String, int>{};
    }
  }
}
