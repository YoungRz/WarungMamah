import 'package:shared_preferences/shared_preferences.dart';

class ProfilePhotoStorage {
  static const String _prefix = 'umkm_profile_photo_';

  static String _buildKey(String accountKey) {
    final normalized = accountKey.trim().toLowerCase();
    return '$_prefix$normalized';
  }

  static Future<void> save(String accountKey, String? fotoUrl) async {
    final key = accountKey.trim();
    if (key.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final storageKey = _buildKey(key);
    final cleaned = fotoUrl?.trim() ?? '';

    if (cleaned.isEmpty) {
      await prefs.remove(storageKey);
    } else {
      await prefs.setString(storageKey, cleaned);
    }
  }

  static Future<String?> load(String accountKey) async {
    final key = accountKey.trim();
    if (key.isEmpty) return null;

    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_buildKey(key))?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  static Future<void> clear(String accountKey) async {
    final key = accountKey.trim();
    if (key.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_buildKey(key));
  }
}