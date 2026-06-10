import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserType {
  normal,
  lowVision,
  blind,
}

class AccessibilityProvider with ChangeNotifier {
  static const String _userTypeKey = 'user_type';
  static const String _blindModeKey = 'blind_mode';
  static const String _highContrastKey = 'high_contrast';
  static const String _fontScaleKey = 'font_scale';
  static const String _voiceNavigationKey = 'voice_navigation';
  static const String _screenReaderKey = 'screen_reader';
  static const String _largeButtonsKey = 'large_buttons';
  static const String _largeIconsKey = 'large_icons';

  UserType _userType = UserType.normal;
  bool _blindMode = false;
  bool _highContrast = false;
  double _fontScale = 1.0;
  bool _voiceNavigation = false;
  bool _screenReader = false;
  bool _largeButtons = false;
  bool _largeIcons = false;
  bool _loaded = false;

  AccessibilityProvider() {
    _loadSettings();
  }

  UserType get userType => _userType;
  bool get blindMode => _blindMode;
  bool get highContrast => _highContrast;
  double get fontScale => _fontScale;
  bool get voiceNavigation => _voiceNavigation;
  bool get screenReader => _screenReader;
  bool get largeButtons => _largeButtons;
  bool get largeIcons => _largeIcons;
  bool get loaded => _loaded;

  double get controlScale => _largeButtons ? 1.3 : 1.0;

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final userTypeStr = prefs.getString(_userTypeKey) ?? 'normal';
    _userType = UserType.values.firstWhere(
      (e) => e.name == userTypeStr,
      orElse: () => UserType.normal,
    );
    _blindMode = prefs.getBool(_blindModeKey) ?? false;
    _highContrast = prefs.getBool(_highContrastKey) ?? false;
    _fontScale = prefs.getDouble(_fontScaleKey) ?? 1.0;
    _voiceNavigation = prefs.getBool(_voiceNavigationKey) ?? false;
    _screenReader = prefs.getBool(_screenReaderKey) ?? false;
    _largeButtons = prefs.getBool(_largeButtonsKey) ?? false;
    _largeIcons = prefs.getBool(_largeIconsKey) ?? false;
    _loaded = true;
    notifyListeners();
  }

  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userTypeKey, _userType.name);
    await prefs.setBool(_blindModeKey, _blindMode);
    await prefs.setBool(_highContrastKey, _highContrast);
    await prefs.setDouble(_fontScaleKey, _fontScale);
    await prefs.setBool(_voiceNavigationKey, _voiceNavigation);
    await prefs.setBool(_screenReaderKey, _screenReader);
    await prefs.setBool(_largeButtonsKey, _largeButtons);
    await prefs.setBool(_largeIconsKey, _largeIcons);
  }

  Future<void> setUserType(UserType type) async {
    _userType = type;
    switch (type) {
      case UserType.blind:
        _screenReader = true;
        _voiceNavigation = true;
        _largeButtons = true;
        _blindMode = true;
        _highContrast = true;
        _fontScale = 1.5;
        _largeIcons = true;
        break;
      case UserType.lowVision:
        _highContrast = true;
        _fontScale = 1.5;
        _largeIcons = true;
        _largeButtons = true;
        _screenReader = false;
        _voiceNavigation = false;
        _blindMode = false;
        break;
      case UserType.normal:
        _highContrast = false;
        _fontScale = 1.0;
        _largeIcons = false;
        _largeButtons = false;
        _screenReader = false;
        _voiceNavigation = false;
        _blindMode = false;
        break;
    }
    await saveSettings();
    notifyListeners();
  }

  Future<void> toggleBlindMode() async {
    _blindMode = !_blindMode;
    await saveSettings();
    notifyListeners();
  }

  Future<void> toggleHighContrast() async {
    _highContrast = !_highContrast;
    await saveSettings();
    notifyListeners();
  }

  Future<void> changeFontScale(double scale) async {
    _fontScale = scale.clamp(1.0, 2.5);
    await saveSettings();
    notifyListeners();
  }

  Future<void> toggleVoiceNavigation() async {
    _voiceNavigation = !_voiceNavigation;
    await saveSettings();
    notifyListeners();
  }

  Future<void> toggleScreenReader() async {
    _screenReader = !_screenReader;
    await saveSettings();
    notifyListeners();
  }

  Future<void> toggleLargeButtons() async {
    _largeButtons = !_largeButtons;
    await saveSettings();
    notifyListeners();
  }

  Future<void> toggleLargeIcons() async {
    _largeIcons = !_largeIcons;
    await saveSettings();
    notifyListeners();
  }

  String get userTypeLabel {
    switch (_userType) {
      case UserType.normal:
        return 'مستخدم عادي';
      case UserType.lowVision:
        return 'ضعيف بصر';
      case UserType.blind:
        return 'كفيف';
    }
  }
}
