import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent application settings backed by SharedPreferences.
class AppSettings extends ChangeNotifier {
  static const _kSound = 'piksel_sound_effects';
  static const _kMusic = 'piksel_music';
  static const _kHaptics = 'piksel_haptics';
  static const _kPro = 'piksel_pro_unlocked';
  static const _kOnboarding = 'piksel_onboarding_done';
  static const _kLang = 'piksel_language';

  bool _soundEffects = true;
  bool _music = true;
  bool _hapticFeedback = true;
  bool _isProUnlocked = false;
  bool _onboardingCompleted = false;
  String _language = 'TÜRKÇE';

  bool get soundEffects => _soundEffects;
  bool get music => _music;
  bool get hapticFeedback => _hapticFeedback;
  bool get isProUnlocked => _isProUnlocked;
  bool get onboardingCompleted => _onboardingCompleted;
  String get language => _language;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEffects = prefs.getBool(_kSound) ?? true;
      _music = prefs.getBool(_kMusic) ?? true;
      _hapticFeedback = prefs.getBool(_kHaptics) ?? true;
      _isProUnlocked = prefs.getBool(_kPro) ?? false;
      _onboardingCompleted = prefs.getBool(_kOnboarding) ?? false;
      _language = prefs.getString(_kLang) ?? 'TÜRKÇE';
      notifyListeners();
    } catch (_) {
      // Safe fallback in environments without SharedPreferences channel
    }
  }

  Future<void> _saveBool(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  Future<void> _saveString(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } catch (_) {}
  }

  void setSoundEffects(bool value) {
    _soundEffects = value;
    _saveBool(_kSound, value);
    notifyListeners();
  }

  void setMusic(bool value) {
    _music = value;
    _saveBool(_kMusic, value);
    notifyListeners();
  }

  void setHapticFeedback(bool value) {
    _hapticFeedback = value;
    _saveBool(_kHaptics, value);
    notifyListeners();
  }

  void setLanguage(String value) {
    _language = value;
    _saveString(_kLang, value);
    notifyListeners();
  }

  void unlockPro() {
    _isProUnlocked = true;
    _saveBool(_kPro, true);
    notifyListeners();
  }

  void completeOnboarding() {
    _onboardingCompleted = true;
    _saveBool(_kOnboarding, true);
    notifyListeners();
  }
}
