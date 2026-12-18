import 'dart:async';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

class VoiceService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isInitialized = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _errorOccurred = false;
  String _currentTtsLanguage = 'ko-KR';

  /// True from the moment we ask the STT engine to listen until the session
  /// ends (done / notListening / error) or we explicitly stop it. Status
  /// callbacks that arrive outside an active session (e.g. from the
  /// `cancel()` we issue before starting a fresh session) are ignored so the
  /// controller never sees a phantom "listening ended" event.
  bool _sessionActive = false;

  static const Map<String, String> _langToTtsLocale = {
    'ko': 'ko-KR',
    'en': 'en-US',
    'ja': 'ja-JP',
    'ar': 'ar-SA',
  };

  // speech_to_text uses the same locale IDs as TTS on Android.
  static const Map<String, String> _langToSttLocale = {
    'ko': 'ko_KR',
    'en': 'en_US',
    'ja': 'ja_JP',
    'ar': 'ar_SA',
  };

  /// Resolve a short language code ("ko"/"en"/"ja"/"ar") to an STT locale ID.
  /// Returns null for unknown codes so STT falls back to its default.
  static String? sttLocaleFor(String? lang) =>
      _langToSttLocale[lang?.toLowerCase()];

  bool get isListening => _isListening;
  bool get isSpeaking => _isSpeaking;
  bool get isInitialized => _isInitialized;

  // Callbacks
  Function(String text, bool isFinal)? onResult;
  Function()? onListeningDone;
  Function(String error)? onError;

  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      _isInitialized = await _speech.initialize(
        onError: (error) {
          _isListening = false;
          _errorOccurred = true;
          // Only surface the error if it belongs to an active session. This
          // prevents a late error from a cancelled session triggering another
          // restart loop.
          if (_sessionActive) {
            _sessionActive = false;
            onError?.call(error.errorMsg);
          }
        },
        onStatus: (status) {
          if (status == 'listening') {
            _isListening = true;
          } else if (status == 'done' || status == 'notListening') {
            _isListening = false;
            if (_sessionActive) {
              _sessionActive = false;
              if (_errorOccurred) {
                _errorOccurred = false;
                // onError already delivered the failure; don't fire "done" too.
              } else {
                onListeningDone?.call();
              }
            }
            _errorOccurred = false;
          }
        },
      );

      await _tts.setLanguage('ko-KR');
      _currentTtsLanguage = 'ko-KR';
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      _tts.setCompletionHandler(() {
        _isSpeaking = false;
      });

      return _isInitialized;
    } catch (e) {
      _isInitialized = false;
      onError?.call('Failed to initialize voice: $e');
      return false;
    }
  }

  Future<void> startListening({String? localeId}) async {
    if (!_isInitialized) {
      final ok = await initialize();
      if (!ok) {
        _isListening = false;
        _sessionActive = false;
        onError?.call('speech_unavailable');
        return;
      }
    }

    // Stop TTS if speaking
    if (_isSpeaking) {
      await stopSpeaking();
    }

    if (_isListening) return;

    // Cancel any lingering STT session to ensure a clean engine state.
    // `_sessionActive` is still false here, so status callbacks caused by the
    // cancel are ignored. Only cancel when the engine actually reports a
    // live session, to avoid spurious notListening callbacks on clean starts.
    _sessionActive = false;
    if (_speech.isListening) {
      try {
        await _speech.cancel();
      } catch (_) {
        // Ignore: the engine may not have a running session to cancel.
      }
    }

    _isListening = true;
    _errorOccurred = false;
    _sessionActive = true;
    try {
      await _speech.listen(
        onResult: (result) {
          onResult?.call(result.recognizedWords, result.finalResult);
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        localeId: localeId,
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
        ),
      );
    } catch (e) {
      // Never leave the service stuck in "listening" if the engine refuses
      // to start (busy client, missing permission, engine restart, ...).
      _isListening = false;
      if (_sessionActive) {
        _sessionActive = false;
        onError?.call('listen_failed: $e');
      }
    }
  }

  Future<void> stopListening() async {
    final hadSession = _sessionActive;
    _sessionActive = false;
    _errorOccurred = false;
    _isListening = false;
    try {
      // Always ask the engine to stop, even if our flag drifted out of sync.
      await _speech.stop();
    } catch (_) {
      // Ignore engine errors when stopping.
    }
    if (hadSession) {
      // Intentionally no onListeningDone: the controller stopped on purpose.
    }
  }

  Future<void> speak(String text, {String? lang}) async {
    if (!_isInitialized) await initialize();

    // Stop listening while speaking
    if (_isListening) {
      await stopListening();
    }

    final targetLocale = _langToTtsLocale[lang?.toLowerCase()] ?? 'ko-KR';
    if (targetLocale != _currentTtsLanguage) {
      await _tts.setLanguage(targetLocale);
      _currentTtsLanguage = targetLocale;
    }

    _isSpeaking = true;
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore TTS stop failures.
    }
    _isSpeaking = false;
  }

  void dispose() {
    _sessionActive = false;
    _isListening = false;
    unawaited(_ignoreErrors(() => _speech.stop()));
    unawaited(_ignoreErrors(() => _speech.cancel()));
    unawaited(_ignoreErrors(() => _tts.stop()));
  }

  static Future<void> _ignoreErrors(Future<dynamic> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Plugin may be unavailable (e.g. in tests or during shutdown).
    }
  }
}
