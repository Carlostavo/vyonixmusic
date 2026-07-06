import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyonixmusic/data/models/song.dart';

class RecentRepository {
  // ignore: prefer_initializing_formals
  RecentRepository({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;
  static const _key = 'recent_songs';
  static const maxRecent = 20;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<List<Song>> getRecentSongs(List<Song> allSongs) async {
    await init();
    final raw = _prefs!.getStringList(_key) ?? [];
    if (raw.isEmpty) return [];

    final songMap = {for (final s in allSongs) s.id: s};
    final recent = <Song>[];
    for (final entry in raw) {
      final id = int.tryParse(entry);
      if (id != null && songMap.containsKey(id)) {
        recent.add(songMap[id]!);
      }
    }
    return recent;
  }

  Future<void> addRecent(Song song) async {
    await init();
    final raw = _prefs!.getStringList(_key) ?? [];
    raw.remove(song.id.toString());
    raw.insert(0, song.id.toString());
    if (raw.length > maxRecent) {
      raw.removeRange(maxRecent, raw.length);
    }
    await _prefs!.setStringList(_key, raw);
  }
}
