import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyonixmusic/data/models/app_theme_profile.dart';

class ThemeRepository {
  // ignore: prefer_initializing_formals
  ThemeRepository({SharedPreferences? prefs}) : _prefs = prefs;

  static const _themeKey = 'vyonix_theme_profile';

  SharedPreferences? _prefs;

  Future<AppThemeProfile> loadTheme() async {
    final prefs = await _instance;
    final encoded = prefs.getString(_themeKey);
    if (encoded == null) return AppThemeProfile.vyonix;

    try {
      final json = jsonDecode(encoded) as Map<String, Object?>;
      return AppThemeProfile.fromJson(json);
    } catch (_) {
      return AppThemeProfile.vyonix;
    }
  }

  Future<void> saveTheme(AppThemeProfile profile) async {
    final prefs = await _instance;
    await prefs.setString(_themeKey, jsonEncode(profile.toJson()));
  }

  Future<SharedPreferences> get _instance async {
    return _prefs ??= await SharedPreferences.getInstance();
  }
}
