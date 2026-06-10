import 'package:flutter/foundation.dart';
import '../services/tts_service.dart';

class TtsProvider with ChangeNotifier {
  final TtsService _ttsService = TtsService();
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  TtsState get state => _ttsService.state;
  double get speechRate => _ttsService.speechRate;
  double get speechPitch => _ttsService.speechPitch;
  int get currentWordIndex => _ttsService.currentWordIndex;
  List<String> get words => _ttsService.words;

  Future<void> init() async {
    await _ttsService.init();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> speak(String text, {String contentId = ''}) async {
    await _ttsService.speak(text, contentId: contentId);
    notifyListeners();
  }

  Future<void> pause() async {
    await _ttsService.pause();
    notifyListeners();
  }

  Future<void> resume() async {
    await _ttsService.resume();
    notifyListeners();
  }

  Future<void> stop() async {
    await _ttsService.stop();
    notifyListeners();
  }

  Future<void> setSpeechRate(double rate) async {
    await _ttsService.setSpeechRate(rate);
    notifyListeners();
  }

  Future<void> setPitch(double pitch) async {
    await _ttsService.setPitch(pitch);
    notifyListeners();
  }

  Future<int?> loadProgress(String contentId) async {
    return await _ttsService.loadProgress(contentId);
  }

  Future<void> saveProgress(String contentId, int wordIndex) async {
    await _ttsService.saveProgress(contentId, wordIndex);
  }
}
