import 'dart:ui' as ui;
import 'package:flutter_tts/flutter_tts.dart';

class VoiceService {
  final FlutterTts _tts = FlutterTts();
  bool _isSpeaking = false;
  String _lastUtterance = '';
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final locale = ui.PlatformDispatcher.instance.locale;
      final ttsLocale = '${locale.languageCode}-${locale.countryCode ?? locale.languageCode.toUpperCase()}';
      var supported = await _tts.setLanguage(ttsLocale);
      if (!supported) {
        await _tts.setLanguage('es-ES');
      }
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() {
        _isSpeaking = false;
      });
    } catch (_) {}
  }

  Future<void> announce(String message) async {
    if (message == _lastUtterance && _isSpeaking) return;
    _lastUtterance = message;
    _isSpeaking = true;
    try {
      await _tts.speak(message);
    } catch (_) {}
  }

  void dispose() {
    _tts.stop();
  }
}
