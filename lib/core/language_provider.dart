import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const _key = 'warung_language_id';
  bool _isIndonesian = true;

  bool get isIndonesian => _isIndonesian;
  Locale get locale => Locale(_isIndonesian ? 'id' : 'en');

  String t(String idText, String enText) {
    return _isIndonesian ? idText : enText;
  }

  Future<void> muatBahasa() async {
    final prefs = await SharedPreferences.getInstance();
    _isIndonesian = prefs.getBool(_key) ?? true;
    notifyListeners();
  }

  Future<void> setIndonesian(bool value) async {
    _isIndonesian = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    await setIndonesian(!_isIndonesian);
  }
}