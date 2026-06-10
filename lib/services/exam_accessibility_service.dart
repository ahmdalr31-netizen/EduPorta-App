import 'package:flutter_tts/flutter_tts.dart';
import '../providers/accessibility_provider.dart';

class ExamAccessibilityService {
  static final ExamAccessibilityService _instance = ExamAccessibilityService._internal();
  factory ExamAccessibilityService() => _instance;
  ExamAccessibilityService._internal();

  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    await _tts.setLanguage('ar-EG');
    await _tts.setSpeechRate(0.9);
    _isInitialized = true;
  }

  Future<void> stop() async {
    await _tts.stop();
  }

  Future<void> speak(String text) async {
    await stop();
    await _tts.speak(text);
  }

  Future<void> pause() async {
    await _tts.pause();
  }

  Future<void> resume() async {
    await _tts.speak('');
  }

  Future<void> readQuestionStructured({
    required int questionNumber,
    required String questionText,
    required List<String> options,
    bool isBlindMode = true,
  }) async {
    await stop();

    final ordinal = _getOrdinal(questionNumber);
    await speak('السؤال $ordinal');
    await Future.delayed(const Duration(milliseconds: 500));

    await speak(questionText);
    await Future.delayed(const Duration(milliseconds: 800));

    await speak('الاختيارات');
    await Future.delayed(const Duration(milliseconds: 400));

    for (int i = 0; i < options.length; i++) {
      final optOrdinal = _getOrdinal(i + 1);
      await speak('الخيار $optOrdinal: ${options[i]}');
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  Future<void> readOptionsOnly(List<String> options) async {
    await stop();
    await speak('الاختيارات');
    await Future.delayed(const Duration(milliseconds: 400));
    for (int i = 0; i < options.length; i++) {
      final optOrdinal = _getOrdinal(i + 1);
      await speak('الخيار $optOrdinal: ${options[i]}');
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  Future<void> readSelectedAnswer(int optionNumber, String optionText) async {
    final ordinal = _getOrdinal(optionNumber);
    await speak('تم اختيار الخيار $ordinal: $optionText');
  }

  Future<void> readQuestionNavigation(int currentQuestion, int totalQuestions) async {
    final ordinal = _getOrdinal(currentQuestion);
    await speak('أنت الآن في السؤال $ordinal من $totalQuestions');
  }

  Future<void> readTimeRemaining(int secondsRemaining) async {
    final minutes = secondsRemaining ~/ 60;
    final seconds = secondsRemaining % 60;
    if (seconds > 0) {
      await speak('متبقي $minutes دقيقة و $seconds ثانية');
    } else {
      await speak('متبقي $minutes دقيقة');
    }
  }

  Future<void> readExamSubmissionPrompt(int unansweredCount) async {
    final buffer = StringBuffer();
    buffer.writeln('أنت على وشك تسليم الامتحان');
    if (unansweredCount > 0) {
      buffer.writeln('ما زال لديك $unansweredCount سؤال غير مجاب عليه');
    }
    await speak(buffer.toString());
  }

  Future<void> confirmCommand(String action) async {
    await speak('تم $action');
  }

  int calculateExtraTimeSeconds(int originalSeconds, UserType userType) {
    final multiplier = switch (userType) {
      UserType.blind => 2.0,
      UserType.lowVision => 1.5,
      UserType.normal => 1.0,
    };
    return (originalSeconds * multiplier).round();
  }

  String _getOrdinal(int number) {
    return switch (number) {
      1 => 'الأول',
      2 => 'الثاني',
      3 => 'الثالث',
      4 => 'الرابع',
      5 => 'الخامس',
      6 => 'السادس',
      7 => 'السابع',
      8 => 'الثامن',
      9 => 'التاسع',
      10 => 'العاشر',
      _ => number.toString(),
    };
  }
}
