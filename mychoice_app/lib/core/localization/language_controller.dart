import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';

/// Stores one app language for the whole device (`app_language`).
///
/// The Language page in the profile tab is the only place to change it. The
/// saved choice is used by every screen, including the guest and login pages
/// before a user signs in, and it stays the same when the user signs in or
/// signs out.
class LanguageController extends ChangeNotifier {
  LanguageController({AppLanguage initialLanguage = AppLanguage.english})
    : _language = initialLanguage;

  /// Device-wide language key.
  static const String key = 'app_language';

  /// Legacy keys from the old per-scope storage. They are only read once to
  /// keep the old choice after an update.
  static const String guestKey = 'app_language_guest';
  static String accountKey(String userId) => 'app_language_user_$userId';

  AppLanguage _language;
  String? _userId;
  SharedPreferences? _prefs;

  AppLanguage get language => _language;
  String? get userId => _userId;

  /// Key of the active scope. Kept for callers and tests; it is now the same
  /// device-wide key for guests and signed-in users.
  String get storageKey => key;

  Future<SharedPreferences?> _preferences() async {
    if (_prefs != null) return _prefs;
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      _prefs = null;
    }
    return _prefs;
  }

  /// Initial load. Reads the device-wide language, or the old per-scope key
  /// when this device was updated from an older version.
  Future<void> initialize({String? userId}) async {
    _userId = userId;
    final prefs = await _preferences();
    final saved =
        prefs?.getString(key) ??
        prefs?.getString(guestKey) ??
        (userId == null ? null : prefs?.getString(accountKey(userId)));
    _language = AppLanguage.fromCode(saved);
    if (saved != null && prefs?.getString(key) == null) {
      await prefs?.setString(key, _language.code);
    }
    notifyListeners();
  }

  /// Called when the signed-in account changes. The language is device-wide,
  /// so it stays the same across login and logout.
  Future<void> updateUser(String? userId) async {
    _userId = userId;
  }

  /// Saves the language for every screen on this device.
  Future<void> setLanguage(AppLanguage language) async {
    _language = language;
    notifyListeners();
    final prefs = await _preferences();
    await prefs?.setString(key, language.code);
  }
}
