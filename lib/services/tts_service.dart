import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TtsState { playing, paused, stopped }

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  TtsState _ttsState = TtsState.stopped;
  double _speechRate = 1.0;
  double _speechPitch = 1.0;
  String _currentContentId = '';
  int _currentWordIndex = 0;
  List<String> _words = [];

  TtsState get state => _ttsState;
  double get speechRate => _speechRate;
  double get speechPitch => _speechPitch;
  int get currentWordIndex => _currentWordIndex;
  List<String> get words => _words;

  Future<void> init() async {
    await _loadSettings();
    await _flutterTts.setLanguage('ar-SA');
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setPitch(_speechPitch);

    _flutterTts.setStartHandler(() {
      _ttsState = TtsState.playing;
    });

    _flutterTts.setCompletionHandler(() {
      _ttsState = TtsState.stopped;
      _currentWordIndex = 0;
      _clearProgress(_currentContentId);
    });

    _flutterTts.setCancelHandler(() {
      _ttsState = TtsState.stopped;
    });

    _flutterTts.setPauseHandler(() {
      _ttsState = TtsState.paused;
      _saveCurrentProgress();
    });

    _flutterTts.setContinueHandler(() {
      _ttsState = TtsState.playing;
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _speechRate = prefs.getDouble('tts_speech_rate') ?? 1.0;
    _speechPitch = prefs.getDouble('tts_speech_pitch') ?? 1.0;
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('tts_speech_rate', _speechRate);
    await prefs.setDouble('tts_speech_pitch', _speechPitch);
  }

  Future<int?> loadProgress(String contentId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('tts_progress_$contentId');
  }

  Future<void> _clearProgress(String contentId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('tts_progress_$contentId');
  }

  Future<void> _saveCurrentProgress() async {
    if (_currentContentId.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('tts_progress_$_currentContentId', _currentWordIndex);
    }
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.5, 2.0);
    await _flutterTts.setSpeechRate(_speechRate);
    await _saveSettings();
  }

  Future<void> setPitch(double pitch) async {
    _speechPitch = pitch.clamp(0.5, 2.0);
    await _flutterTts.setPitch(_speechPitch);
    await _saveSettings();
  }

  Future<void> setLanguage(String langCode) async {
    await _flutterTts.setLanguage(langCode);
  }

  Future<void> speak(String text, {String contentId = ''}) async {
    if (_ttsState == TtsState.playing) {
      await stop();
    }
    _currentContentId = contentId;
    _words = text.split(RegExp(r'\s+'));

    // Check for saved progress
    if (contentId.isNotEmpty) {
      final savedIndex = await loadProgress(contentId);
      if (savedIndex != null && savedIndex > 0 && savedIndex < _words.length) {
        _currentWordIndex = savedIndex;
        // Speak from saved position
        final textFromPosition = _words.skip(savedIndex).join(' ');
        await _flutterTts.speak(textFromPosition);
        return;
      }
    }

    _currentWordIndex = 0;
    await _flutterTts.speak(text);
  }

  Future<void> pause() async {
    await _flutterTts.pause();
    await _saveCurrentProgress();
  }

  Future<void> resume() async {
    if (_words.isNotEmpty && _currentWordIndex < _words.length) {
      final textFromPosition = _words.skip(_currentWordIndex).join(' ');
      await _flutterTts.speak(textFromPosition);
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
    _currentWordIndex = 0;
    await _clearProgress(_currentContentId);
  }
}
