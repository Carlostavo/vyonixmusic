import 'package:shared_preferences/shared_preferences.dart';

class FavoritesRepository {
  static const _key = 'favorite_song_ids';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<Set<int>> getFavoriteIds() async {
    await init();
    final raw = _prefs!.getStringList(_key) ?? const [];
    return raw.map(int.parse).toSet();
  }

  Future<bool> isFavorite(int songId) async {
    final ids = await getFavoriteIds();
    return ids.contains(songId);
  }

  Future<void> toggleFavorite(int songId) async {
    await init();
    final ids = await getFavoriteIds();
    if (!ids.add(songId)) {
      ids.remove(songId);
    }
    await _prefs!.setStringList(
      _key,
      ids.map((id) => id.toString()).toList()..sort(),
    );
  }
}
