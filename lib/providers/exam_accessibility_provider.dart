import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/exam_accessibility_service.dart';
import 'accessibility_provider.dart';

class ExamAccessibilityProvider with ChangeNotifier {
  final ExamAccessibilityService _service = ExamAccessibilityService();
  final SpeechToText _speechToText = SpeechToText();

  int _currentQuestionIndex = 0;
  bool _isBlindMode = false;
  bool _isListeningForCommands = false;
  bool _isInitialized = false;

  // Analytics
  int _voiceCommandsUsed = 0;
  int _questionsReadAgain = 0;
  int _navigationCommands = 0;
  int _answerCommands = 0;

  int get currentQuestionIndex => _currentQuestionIndex;
  bool get isBlindMode => _isBlindMode;
  bool get isListeningForCommands => _isListeningForCommands;
  int get voiceCommandsUsed => _voiceCommandsUsed;
  int get questionsReadAgain => _questionsReadAgain;
  int get navigationCommands => _navigationCommands;
  int get answerCommands => _answerCommands;

  final List<Function(ExamVoiceCommand)> _commandListeners = [];

  ExamAccessibilityProvider(this._accessibilityProvider) {
    _init();
  }

  final AccessibilityProvider _accessibilityProvider;

  Future<void> _init() async {
    if (_isInitialized) return;
    await _service.init();
    _isBlindMode = _accessibilityProvider.userType == UserType.blind;
    _isInitialized = true;
    notifyListeners();
  }

  void initBlindMode() {
    _isBlindMode = _accessibilityProvider.userType == UserType.blind;
    notifyListeners();
  }

  void addCommandListener(Function(ExamVoiceCommand) listener) {
    if (!_commandListeners.contains(listener)) {
      _commandListeners.add(listener);
    }
  }

  void removeCommandListener(Function(ExamVoiceCommand) listener) {
    _commandListeners.remove(listener);
  }

  Future<void> startListening() async {
    if (_isListeningForCommands) return;
    if (await _speechToText.initialize()) {
      _isListeningForCommands = true;
      notifyListeners();
      _speechToText.listen(
        onResult: (result) {
          if (result.finalResult) {
            _parseCommand(result.recognizedWords);
          }
        },
        listenFor: const Duration(minutes: 30),
        pauseFor: const Duration(milliseconds: 1500),
        partialResults: true,
        localeId: 'ar-EG',
      );
    }
  }

  void stopListening() {
    _speechToText.stop();
    _isListeningForCommands = false;
    notifyListeners();
  }

  void _parseCommand(String command) {
    final lowerCommand = command.toLowerCase().trim();
    bool handled = false;

    if (_checkAnswerCommand(lowerCommand)) {
      handled = true;
    } else if (_checkNavigationCommand(lowerCommand)) {
      handled = true;
    } else if (_checkReadingCommand(lowerCommand)) {
      handled = true;
    } else if (_checkInfoCommand(lowerCommand)) {
      handled = true;
    }

    if (handled) {
      _voiceCommandsUsed++;
      notifyListeners();
    }
  }

  bool _checkAnswerCommand(String command) {
    // Answer commands
    final commands = [
      ['اختر الأول', 'الخيار الأول', 'خيار 1', 1],
      ['اختر الثاني', 'الخيار الثاني', 'خيار 2', 2],
      ['اختر الثالث', 'الخيار الثالث', 'خيار 3', 3],
      ['اختر الرابع', 'الخيار الرابع', 'خيار 4', 4],
      ['اختر الخامس', 'الخيار الخامس', 'خيار 5', 5],
      ['اختر السادس', 'الخيار السادس', 'خيار 6', 6],
    ];

    for (var entry in commands) {
      final phrases = entry.sublist(0, entry.length - 1) as List<String>;
      final optionNumber = entry.last as int;
      for (var phrase in phrases) {
        if (command.contains(phrase)) {
          _answerCommands++;
          _emitCommand(ExamVoiceCommand.selectOption(optionNumber));
          return true;
        }
      }
    }

    return false;
  }

  bool _checkNavigationCommand(String command) {
    if (command.contains('السؤال التالي')) {
      _navigationCommands++;
      _emitCommand(ExamVoiceCommand.nextQuestion());
      return true;
    } else if (command.contains('السؤال السابق')) {
      _navigationCommands++;
      _emitCommand(ExamVoiceCommand.previousQuestion());
      return true;
    }
    return false;
  }

  bool _checkReadingCommand(String command) {
    if (command.contains('أعد القراءة') || command.contains('اقرأ مرة أخرى')) {
      _questionsReadAgain++;
      _emitCommand(ExamVoiceCommand.readAgain());
      return true;
    } else if (command.contains('اقرأ الاختيارات') || command.contains('اقرأ الخيارات')) {
      _emitCommand(ExamVoiceCommand.readOptions());
      return true;
    }
    return false;
  }

  bool _checkInfoCommand(String command) {
    if (command.contains('كم تبقى من الوقت') || command.contains('الوقت المتبقي')) {
      _emitCommand(ExamVoiceCommand.readTimeLeft());
      return true;
    } else if (command.contains('ما رقم السؤال') || command.contains('أين أنا')) {
      _emitCommand(ExamVoiceCommand.readCurrentQuestionNumber());
      return true;
    }
    return false;
  }

  void _emitCommand(ExamVoiceCommand command) {
    for (var listener in _commandListeners) {
      listener(command);
    }
  }

  void updateCurrentQuestion(int index) {
    _currentQuestionIndex = index;
    notifyListeners();
  }

  Future<void> readCurrentQuestionStructured(
    int questionNumber,
    String questionText,
    List<String> options,
  ) async {
    await _service.readQuestionStructured(
      questionNumber: questionNumber,
      questionText: questionText,
      options: options,
      isBlindMode: _isBlindMode,
    );
  }

  Future<void> readAgain(
    int questionNumber,
    String questionText,
    List<String> options,
  ) async {
    await _service.readQuestionStructured(
      questionNumber: questionNumber,
      questionText: questionText,
      options: options,
      isBlindMode: _isBlindMode,
    );
  }

  Future<void> readOptionsOnly(List<String> options) async {
    await _service.readOptionsOnly(options);
  }

  Future<void> readSelectedAnswer(int optionNumber, String optionText) async {
    await _service.readSelectedAnswer(optionNumber, optionText);
  }

  Future<void> readQuestionNavigation(int currentQuestion, int totalQuestions) async {
    await _service.readQuestionNavigation(currentQuestion, totalQuestions);
  }

  Future<void> readTimeRemaining(int secondsRemaining) async {
    await _service.readTimeRemaining(secondsRemaining);
  }

  Future<void> confirmCommand(String action) async {
    await _service.confirmCommand(action);
  }

  Future<void> stopReading() async {
    await _service.stop();
  }

  int calculateExtraTimeSeconds(int originalSeconds) {
    return _service.calculateExtraTimeSeconds(originalSeconds, _accessibilityProvider.userType);
  }
}

sealed class ExamVoiceCommand {
  factory ExamVoiceCommand.selectOption(int number) = SelectOptionCommand;
  factory ExamVoiceCommand.nextQuestion() = NextQuestionCommand;
  factory ExamVoiceCommand.previousQuestion() = PreviousQuestionCommand;
  factory ExamVoiceCommand.readAgain() = ReadAgainCommand;
  factory ExamVoiceCommand.readOptions() = ReadOptionsCommand;
  factory ExamVoiceCommand.readTimeLeft() = ReadTimeLeftCommand;
  factory ExamVoiceCommand.readCurrentQuestionNumber() = ReadCurrentQuestionNumberCommand;
}

class SelectOptionCommand implements ExamVoiceCommand {
  final int optionNumber;
  SelectOptionCommand(this.optionNumber);
}

class NextQuestionCommand implements ExamVoiceCommand {}
class PreviousQuestionCommand implements ExamVoiceCommand {}
class ReadAgainCommand implements ExamVoiceCommand {}
class ReadOptionsCommand implements ExamVoiceCommand {}
class ReadTimeLeftCommand implements ExamVoiceCommand {}
class ReadCurrentQuestionNumberCommand implements ExamVoiceCommand {}
