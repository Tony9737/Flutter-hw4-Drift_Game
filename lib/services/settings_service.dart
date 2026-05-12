import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _bgmVolKey = 'bgm_volume';
  static const String _sfxVolKey = 'sfx_volume';
  static const String _selectedBgmKey = 'selected_bgm_index'; // -1 代表隨機

  static Future<void> saveSettings({
    required double bgmVol,
    required double sfxVol,
    required int bgmIndex,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_bgmVolKey, bgmVol);
    await prefs.setDouble(_sfxVolKey, sfxVol);
    await prefs.setInt(_selectedBgmKey, bgmIndex);
  }

  static Future<Map<String, dynamic>> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'bgmVol': prefs.getDouble(_bgmVolKey) ?? 0.5,
      'sfxVol': prefs.getDouble(_sfxVolKey) ?? 0.7,
      'bgmIndex': prefs.getInt(_selectedBgmKey) ?? -1,
    };
  }
}