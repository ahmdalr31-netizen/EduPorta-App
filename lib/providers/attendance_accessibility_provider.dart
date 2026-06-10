import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'accessibility_provider.dart';

class AttendanceAccessibilityProvider with ChangeNotifier {
  final SpeechToText _speechToText = SpeechToText();
  bool _isListening = false;
  String _currentPin = '';
  bool _useVoiceCommands = false;

  bool get isListening => _isListening;
  String get currentPin => _currentPin;
  bool get useVoiceCommands => _useVoiceCommands;

  Future<void> toggleVoiceCommands(bool value) async {
    _useVoiceCommands = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('attendance_use_voice_commands', value);
    notifyListeners();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _useVoiceCommands = prefs.getBool('attendance_use_voice_commands') ??
        (AccessibilityProvider().userType == UserType.blind);
    notifyListeners();
  }

  Future<bool> startListening() async {
    if (!await _speechToText.initialize()) return false;
    _isListening = true;
    notifyListeners();
    _speechToText.listen(
      onResult: (result) {
        _handleVoiceResult(result.recognizedWords);
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 2),
    );
    return true;
  }

  void stopListening() {
    _speechToText.stop();
    _isListening = false;
    notifyListeners();
  }

  void _handleVoiceResult(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) {
      _currentPin = digits;
      notifyListeners();
    }
  }

  void setPin(String pin) {
    _currentPin = pin;
    notifyListeners();
  }

  void clearPin() {
    _currentPin = '';
    notifyListeners();
  }
}
