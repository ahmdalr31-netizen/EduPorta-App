import 'package:flutter_tts/flutter_tts.dart';

class AttendanceAccessibilityService {
  static final AttendanceAccessibilityService _instance =
      AttendanceAccessibilityService._internal();
  factory AttendanceAccessibilityService() => _instance;
  AttendanceAccessibilityService._internal();

  final FlutterTts _tts = FlutterTts();

  Future<void> speak(String text) async {
    await _tts.stop();
    await _tts.setLanguage('ar-SA');
    await _tts.speak(text);
  }

  Future<void> speakCode(String code) async {
    await _tts.stop();
    await _tts.setLanguage('ar-SA');
    await _tts.speak('كود الحضور هو');
    await Future.delayed(const Duration(milliseconds: 300));
    for (var char in code.split('')) {
      await _tts.speak(char);
      await Future.delayed(const Duration(milliseconds: 400));
    }
  }

  Future<void> speakSuccess() async {
    await speak('تم تسجيل الحضور بنجاح');
  }

  Future<void> speakError(String error) async {
    await speak(error);
  }

  Future<void> stop() async {
    await _tts.stop();
  }
}
