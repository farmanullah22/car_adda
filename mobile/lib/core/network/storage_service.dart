import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

class StorageService {
  static const _tokenKey = 'mardan_adda_jwt_token';
  static const _rememberEmailKey = 'mardan_adda_remember_identifier';
  static const _onboardingKey = 'mardan_adda_onboarding_seen';
  static const _darkModeKey = 'mardan_adda_dark_mode';
  static const _baseUrlKey = 'mardan_adda_api_base_url';
  static const _languageKey = 'mardan_adda_language';
  static const _demoStateKey = 'mardan_adda_demo_state_v2';

  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<void> saveToken(String token) => _secure.write(key: _tokenKey, value: token);

  Future<String?> getToken() => _secure.read(key: _tokenKey);

  Future<void> deleteToken() => _secure.delete(key: _tokenKey);

  Future<void> saveRememberedIdentifier(String? identifier) async {
    if (identifier == null || identifier.isEmpty) {
      await _secure.delete(key: _rememberEmailKey);
    } else {
      await _secure.write(key: _rememberEmailKey, value: identifier);
    }
  }

  Future<String?> getRememberedIdentifier() => _secure.read(key: _rememberEmailKey);

  Future<void> setOnboardingSeen(bool seen) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_onboardingKey, seen);
  }

  Future<bool> isOnboardingSeen() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> setDarkMode(bool isDark) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_darkModeKey, isDark);
  }

  Future<bool> isDarkMode() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> setApiBaseUrl(String url) async {
    final prefs = await _getPrefs();
    await prefs.setString(_baseUrlKey, url.trim());
  }

  Future<String> getApiBaseUrl() async {
    final prefs = await _getPrefs();
    final saved = prefs.getString(_baseUrlKey);
    if (saved != null && saved.isNotEmpty) return saved;
    return ApiConstants.defaultBaseUrl;
  }

  Future<void> setLanguage(String langCode) async {
    final prefs = await _getPrefs();
    await prefs.setString(_languageKey, langCode);
  }

  Future<String> getLanguage() async {
    final prefs = await _getPrefs();
    return prefs.getString(_languageKey) ?? 'ur';
  }

  Future<void> saveDemoStateJson(String jsonStr) async {
    final prefs = await _getPrefs();
    await prefs.setString(_demoStateKey, jsonStr);
  }

  Future<String?> getDemoStateJson() async {
    final prefs = await _getPrefs();
    return prefs.getString(_demoStateKey);
  }

  Future<void> clearDemoStateJson() async {
    final prefs = await _getPrefs();
    await prefs.remove(_demoStateKey);
  }
}
