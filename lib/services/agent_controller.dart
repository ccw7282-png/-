import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_service.dart';
import 'voice_service.dart';
import 'screen_capture_service.dart';

enum AgentState {
  idle,
  listening,
  capturing,
  analyzing,
  speaking,
  waitingConfirmation,
  executingAction,
}

class ConversationEntry {
  final String text;
  final bool isUser;
  final Uint8List? screenshotBytes;
  final DateTime timestamp;

  ConversationEntry({
    required this.text,
    required this.isUser,
    this.screenshotBytes,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class _UiSnapshot {
  final String? rawTree;
  final String? packageName;
  final List<Map<String, dynamic>> elements;
  final bool hasFocusedEditable;

  const _UiSnapshot({
    required this.rawTree,
    required this.packageName,
    required this.elements,
    required this.hasFocusedEditable,
  });

  String get signature => rawTree ?? '';
}

class AgentController extends ChangeNotifier {
  final AiService _aiService = AiService();
  final VoiceService _voiceService = VoiceService();
  final ScreenCaptureManager _screenCapture = ScreenCaptureManager();

  AgentState _state = AgentState.idle;
  AgentState get state => _state;

  final List<ConversationEntry> _conversation = [];
  List<ConversationEntry> get conversation => List.unmodifiable(_conversation);

  String _statusMessage = _idleStatus['ko']!;
  String get statusMessage => _statusMessage;

  Uint8List? _lastScreenshotBytes;
  Uint8List? get lastScreenshotBytes => _lastScreenshotBytes;

  String? _currentTranscript = '';
  String? get currentTranscript => _currentTranscript;

  bool _isActive = false;
  bool get isActive => _isActive;

  int _listenRetryCount = 0;
  static const int _maxListenRetries = 3;

  static const int _maxStepsPerCommand = 50;
  static const Duration _uiPollInterval = Duration(milliseconds: 120);
  static const Duration _tapReadyTimeout = Duration(milliseconds: 900);
  static const Duration _typeReadyTimeout = Duration(milliseconds: 900);
  static const Duration _navigationReadyTimeout = Duration(milliseconds: 1200);
  static const Duration _openAppReadyTimeout = Duration(milliseconds: 2500);

  bool _cancelRequested = false;

  bool _isAskingForFurtherHelp = false;

  /// True while a session was started by a typed command (not the mic).
  /// Such a session does not open the microphone and returns to idle when done.
  bool _textOnlySession = false;

  /// Language code of the most recent agent reply ("ko", "en", "ja" or "ar").
  /// Used to localize follow-ups, cancel-word detection, TTS, and STT locale.
  String _currentLang = 'ko';
  String get currentLang => _currentLang;

  static const String _langPrefKey = 'lucy_lang';
  static const Set<String> _supportedLangs = {'ko', 'en', 'ja', 'ar'};

  static const Map<String, String> _idleStatus = {
    'ko': '화면을 보고 앱 조작을 도와드려요',
    'en': 'I can see your screen and help you interact with apps',
  };
  String get _idleStatusMessage => _idleStatus[_currentLang] ?? _idleStatus['en']!;

  /// Returns [ko] when the current language is Korean, otherwise [en].
  String _tr(String ko, String en) => _currentLang == 'ko' ? ko : en;

  /// Set the UI/voice language. Persists across restarts. Restarts the
  /// listener if currently active so STT picks up the new locale.
  Future<void> setLanguage(String lang) async {
    final normalized = lang.toLowerCase();
    if (!_supportedLangs.contains(normalized)) return;
    if (_currentLang == normalized) return;
    _currentLang = normalized;
    if (_state == AgentState.idle) {
      _statusMessage = _idleStatusMessage;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langPrefKey, normalized);
    if (_isActive && _state == AgentState.listening) {
      await _voiceService.stopListening();
      _startListening();
    }
  }

  static const Map<String, String> _followUps = {
    'ko': '추가로 도움이 필요하신가요?',
    'en': 'Do you need any further help?',
    'ja': '他に何かお手伝いできることはありますか？',
    'ar': 'هل تحتاج إلى أي مساعدة أخرى؟',
  };
  static const Map<String, String> _stoppingMessages = {
    'ko': '알겠습니다. 에이전트를 중지할게요.',
    'en': 'Alright, stopping the agent.',
    'ja': 'わかりました。エージェントを停止します。',
    'ar': 'حسنًا، سأوقف المساعد الآن.',
  };

  // Patterns that mean "no, I'm done" when replying to the follow-up prompt.
  static final RegExp _negativeEn = RegExp(
    r'^(no|nope|nah|stop|exit|nothing|not\b.*)$',
  );
  // Korean forms of "no", "stop", "that's enough", "done".
  static final RegExp _negativeKo = RegExp(
    r'^(더\s*이상\s*)?(아니|아뇨|아니요|아니오|괜찮|됐어|됐어요|됐습니다|그만|중지|정지|멈춰|멈춰줘|필요\s*없|필요\s*없어|없어|없어요|끝|종료|하지\s*마|하지마|안\s*할래|안할래|싫어)',
  );
  // Hiragana/katakana/kanji forms of "no", "stop", "that's enough", "done".
  static final RegExp _negativeJa = RegExp(
    r'(いいえ|いえ|けっこう|結構|もういい|もう大丈夫|大丈夫|終了|終わり|やめて|止めて|停止|いらない|不要|ない)',
  );
  // Arabic forms: "no", "stop", "enough", "done", "nothing".
  static final RegExp _negativeAr = RegExp(
    r'(لا|كلا|توقف|قف|اوقف|أوقف|اكتفي|يكفي|كفى|انتهى|انتهيت|خلاص|لا شيء|لا شكرا|لا شكرًا)',
  );

  AiService get aiService => _aiService;
  ScreenCaptureManager get screenCapture => _screenCapture;

  /// Whether a cancel has been requested by the user.
  bool get cancelRequested => _cancelRequested;

  /// Force-stop the current agent loop immediately.
  void requestCancel() {
    _cancelRequested = true;
    _voiceService.stopSpeaking();
    notifyListeners();
  }

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString(_langPrefKey);
    if (savedLang != null && _supportedLangs.contains(savedLang)) {
      _currentLang = savedLang;
    }
    _statusMessage = _idleStatusMessage;

    await _voiceService.initialize();

    // Wire native stop notification action → requestCancel
    _screenCapture.onForceStop = () {
      if (_isActive) {
        requestCancel();
      }
    };

    _voiceService.onResult = (text, isFinal) {
      _currentTranscript = text;
      if (isFinal && text.isNotEmpty) {
        _handleUserInput(text);
      }
      notifyListeners();
    };

    _voiceService.onListeningDone = () {
      if (_state == AgentState.listening &&
          _currentTranscript?.isEmpty == true) {
        if (_isActive) {
          _listenRetryCount++;
          if (_listenRetryCount > _maxListenRetries) {
            print(
              'Listening retry limit reached ($_maxListenRetries). Stopping.',
            );
            _listenRetryCount = 0;
            _statusMessage = _tr(
              '듣기 시간이 초과되었습니다. 다시 시작하려면 탭하세요.',
              'Listening timed out. Tap to restart.',
            );
            _setState(AgentState.idle);
            _isActive = false;
            notifyListeners();
            return;
          }
          Future.delayed(const Duration(seconds: 2), () {
            if (_isActive && _state == AgentState.listening) {
              _startListening();
            }
          });
        }
      } else {
        _listenRetryCount = 0;
      }
    };

    _voiceService.onError = (error) {
      print('Voice error: $error');
      if (_isActive && _state == AgentState.listening) {
        if (error == 'error_busy' || error == 'error_client') {
          // Avoid infinite loops if Android STT client is busy or STT dead.
          return;
        }
        Future.delayed(const Duration(seconds: 1), () {
          if (_isActive) _startListening();
        });
      }
    };
  }

  void configureAi(String apiKey) {
    _aiService.configure(apiKey);
    notifyListeners();
  }

  Future<void> toggleAgent() async {
    if (_isActive) {
      await stopAgent();
    } else {
      await startAgent();
    }
  }

  Future<void> startAgent() async {
    if (!_aiService.isConfigured) {
      _statusMessage = _tr(
        '⚠️ 먼저 Gemini API 키를 설정해 주세요',
        '⚠️ Please set your Gemini API key first',
      );
      notifyListeners();
      return;
    }

    _isActive = true;
    _textOnlySession = false;
    _addConversation(
      _tr(
        '에이전트를 시작했습니다. 명령을 기다리는 중이에요. 다른 앱을 조작 중일 때 멈추려면 알림을 열고 "Lucy 중지"를 누르세요.',
        'Agent started. Listening for your commands. To stop Lucy while it is in another app, open notifications and tap "Stop Lucy".',
      ),
      false,
    );
    _statusMessage = _tr(
      '듣는 중... 멈추려면 알림을 여세요.',
      'Listening... Open notifications to stop Lucy.',
    );
    _isAskingForFurtherHelp = false;
    notifyListeners();

    // Request screen capture permission
    final hasScreenPermission = await _screenCapture.requestPermission();
    if (!hasScreenPermission) {
      _addConversation(
        _tr(
          '⚠️ 화면 캡처 권한이 거부되었습니다. 대화는 가능하지만 화면을 볼 수 없어요.',
          '⚠️ Screen capture permission denied. I can still listen and talk, but cannot see the screen.',
        ),
        false,
      );
    }

    // Check if accessibility service is enabled
    final hasAccessibility = await _screenCapture.isAccessibilityEnabled();
    if (!hasAccessibility) {
      _addConversation(_accessibilityOffMessage(), false);
    }

    _listenRetryCount = 0;
    _startListening();
  }

  String _accessibilityOffMessage() => _tr(
    '⚠️ 접근성 서비스가 꺼져 있습니다. 화면은 볼 수 있지만 탭·입력·스와이프를 할 수 없어요. '
        '설정 → 접근성 → Lucy KR에서 켜 주세요.',
    '⚠️ Accessibility service not enabled. I can see the screen but cannot perform actions (tap, type, swipe). '
        'Go to Settings → Accessibility → Lucy to enable it.',
  );

  Future<void> stopAgent() async {
    _isActive = false;
    _textOnlySession = false;
    _cancelRequested = false;
    await _voiceService.stopListening();
    await _voiceService.stopSpeaking();
    _setState(AgentState.idle);
    _statusMessage = _idleStatusMessage;
    _addConversation(_tr('에이전트를 중지했습니다.', 'Agent stopped.'), false);
    notifyListeners();
  }

  Future<void> _startListening() async {
    if (!_isActive) return;
    _setState(AgentState.listening);
    _statusMessage = _tr(
      '🎤 듣는 중... 멈추려면 알림을 여세요.',
      '🎤 Listening... Open notifications to stop Lucy.',
    );
    _currentTranscript = '';
    notifyListeners();

    await _voiceService.startListening(
      localeId: VoiceService.sttLocaleFor(_currentLang),
    );
  }

  /// Handle a typed command from the text input bar.
  ///
  /// Works whether the agent is listening or idle. When idle it runs a silent
  /// text-only session: the microphone is never opened and the agent returns
  /// to idle once the task finishes.
  Future<void> submitTextCommand(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (!_aiService.isConfigured) {
      _statusMessage = _tr(
        '⚠️ 먼저 Gemini API 키를 설정해 주세요',
        '⚠️ Please set your Gemini API key first',
      );
      notifyListeners();
      return;
    }

    // Ignore typed commands while a step is already running.
    if (_state != AgentState.idle && _state != AgentState.listening) {
      return;
    }

    if (!_isActive) {
      _textOnlySession = true;
      _isActive = true;
      _isAskingForFurtherHelp = false;

      final hasScreenPermission = await _screenCapture.requestPermission();
      if (!hasScreenPermission) {
        _addConversation(
          _tr(
            '⚠️ 화면 캡처 권한이 거부되었습니다. 대화는 가능하지만 화면을 볼 수 없어요.',
            '⚠️ Screen capture permission denied. I can still listen and talk, but cannot see the screen.',
          ),
          false,
        );
      }

      final hasAccessibility = await _screenCapture.isAccessibilityEnabled();
      if (!hasAccessibility) {
        _addConversation(_accessibilityOffMessage(), false);
      }
    }

    await _processUserInput(trimmed);
  }

  /// Main handler: user says something → agent loop begins.
  Future<void> _handleUserInput(String text) async {
    if (!_isActive || _state != AgentState.listening) return;
    await _processUserInput(text);
  }

  /// Shared path for voice and typed commands.
  Future<void> _processUserInput(String text) async {
    // Immediately change state to prevent multiple STT events or auto-restarts
    _setState(AgentState.analyzing);
    await _voiceService.stopListening();

    _addConversation(text, true);
    _currentTranscript = '';

    if (_isAskingForFurtherHelp) {
      _isAskingForFurtherHelp = false;
      final trimmed = text.trim();
      final textLowerAscii = trimmed.toLowerCase().replaceAll(
        RegExp(r'[^\w\s]'),
        '',
      );
      final isNegative =
          _negativeEn.hasMatch(textLowerAscii) ||
          _negativeKo.hasMatch(trimmed) ||
          _negativeJa.hasMatch(trimmed) ||
          _negativeAr.hasMatch(trimmed);
      if (isNegative) {
        _setState(AgentState.speaking);
        final stopMsg =
            _stoppingMessages[_currentLang] ?? _stoppingMessages['en']!;
        _addConversation(stopMsg, false);
        await _voiceService.speak(stopMsg, lang: _currentLang);

        await Future.delayed(const Duration(milliseconds: 500));
        while (_voiceService.isSpeaking) {
          await Future.delayed(const Duration(milliseconds: 200));
        }

        await stopAgent();
        return;
      }
    }

    await _runAgentLoop(text);

    if (_isActive) {
      if (_textOnlySession) {
        // Typed-command session finished: go back to idle without opening the mic.
        _textOnlySession = false;
        _isActive = false;
        _setState(AgentState.idle);
        _statusMessage = _idleStatusMessage;
        notifyListeners();
      } else {
        // Resume listening after the loop completes
        _startListening();
      }
    }
  }

  /// The core agent loop: capture → analyze → act → repeat.
  Future<void> _runAgentLoop(String userMessage) async {
    _cancelRequested = false;
    int step = 0;
    String currentMessage = userMessage;

    // Show persistent stop notification while Lucy is active
    await _screenCapture.showStopOverlay();

    // Fetch screen size once for the whole loop
    final screenSize = await _screenCapture.getScreenSize();

    while (step < _maxStepsPerCommand && _isActive && !_cancelRequested) {
      step++;

      // 1. Capture screenshot (with retries for reliability after app switches)
      _setState(AgentState.capturing);
      _statusMessage = _tr(
        '📸 화면 캡처 중... ($step단계)',
        '📸 Capturing screen... (step $step)',
      );
      notifyListeners();

      final screenshotFuture = _captureScreenWithRetry();
      final uiSnapshotFuture = _fetchUiSnapshot();

      final screenshotBytes = await screenshotFuture;
      if (screenshotBytes != null) {
        _lastScreenshotBytes = screenshotBytes;
      }

      if (_cancelRequested) break;

      // 1b. Fetch UI tree from accessibility service (runs in parallel-ready)
      final uiSnapshot = await uiSnapshotFuture;
      final uiTree = uiSnapshot?.rawTree;

      if (_cancelRequested) break;

      // 2. Send to AI (with screenshot + UI tree)
      _setState(AgentState.analyzing);
      _statusMessage = _tr(
        '🤖 생각 중... ($step단계)',
        '🤖 Thinking... (step $step)',
      );
      notifyListeners();

      final agentResponse = await _aiService.agentChat(
        currentMessage,
        imageBytes: screenshotBytes,
        screenSize: screenSize,
        uiTree: uiTree,
      );

      if (_cancelRequested) break;

      // Update the current language from the AI's tag (falls back to previous).
      if (_supportedLangs.contains(agentResponse.lang) &&
          agentResponse.lang != _currentLang) {
        _currentLang = agentResponse.lang;
        // Persist so next launch + STT locale match what the user actually spoke.
        unawaited(
          SharedPreferences.getInstance().then(
            (prefs) => prefs.setString(_langPrefKey, _currentLang),
          ),
        );
      }

      // Show AI response and action summary in conversation
      String speakText = agentResponse.speak;
      if (agentResponse.done) {
        if (speakText.isNotEmpty &&
            !speakText.endsWith(' ') &&
            !speakText.endsWith('\n')) {
          speakText += ' ';
        }
        speakText += _followUps[_currentLang] ?? _followUps['en']!;
        _isAskingForFurtherHelp = true;
      } else {
        _isAskingForFurtherHelp = false;
      }

      String displayText = speakText;
      if (agentResponse.actions.isNotEmpty) {
        final actionSummary = agentResponse.actions
            .map(
              (a) => '⚡ ${a.type}${a.params.isNotEmpty ? ': ${a.params}' : ''}',
            )
            .join('\n');
        displayText = displayText.isEmpty
            ? actionSummary
            : '$displayText\n\n$actionSummary';
      }
      if (displayText.trim().isNotEmpty) {
        _addConversation(displayText, false, screenshotBytes: screenshotBytes);
      }

      if (_cancelRequested) break;

      // 3. Execute actions
      if (agentResponse.actions.isNotEmpty) {
        _setState(AgentState.executingAction);
        _statusMessage = _tr(
          '⚡ 동작 실행 중... ($step단계)',
          '⚡ Executing actions... (step $step)',
        );
        notifyListeners();

        var latestSnapshot = uiSnapshot;
        for (final action in agentResponse.actions) {
          if (_cancelRequested) break;
          latestSnapshot = await _executeAction(action, latestSnapshot);
        }
      }

      if (_cancelRequested) break;

      // 4. Speak the response (only speak if done or has something to say)
      if (speakText.isNotEmpty) {
        _setState(AgentState.speaking);
        _statusMessage = _tr('🔊 말하는 중...', '🔊 Speaking...');
        notifyListeners();

        final ttsText = _trimForTts(speakText);
        await _voiceService.speak(ttsText, lang: _currentLang);

        // Wait for TTS to finish
        await Future.delayed(const Duration(milliseconds: 500));
        while (_voiceService.isSpeaking && !_cancelRequested) {
          await Future.delayed(const Duration(milliseconds: 200));
        }
      }

      if (_cancelRequested) break;

      // 5. Check if done
      if (agentResponse.done) {
        break;
      }

      // Not done → continue the loop with a follow-up message
      currentMessage =
          'I have executed the actions. Here is the updated screen. Continue with the task.';
      // If screenshot capture might fail next iteration, the AI will still
      // receive the message but without an image. The retry logic in
      // _captureScreenWithRetry handles this by making multiple attempts.
    }

    // Always hide the stop notification when the loop ends
    await _screenCapture.hideStopOverlay();

    // Handle cancellation
    if (_cancelRequested) {
      _cancelRequested = false;
      _addConversation(_tr('🛑 사용자가 중지했습니다.', '🛑 Stopped by user.'), false);
      return;
    }

    if (step >= _maxStepsPerCommand) {
      _addConversation(
        _tr(
          '⚠️ 최대 단계($_maxStepsPerCommand)에 도달해 중지합니다.',
          '⚠️ Reached maximum steps ($_maxStepsPerCommand). Stopping.',
        ),
        false,
      );
    }
  }

  /// Capture the screen with retry logic.
  /// After navigating to another app, the first capture attempt may return null
  /// because the VirtualDisplay hasn't rendered a fresh frame yet. Retrying
  /// with increasing delays ensures we eventually get a valid screenshot.
  Future<Uint8List?> _captureScreenWithRetry({int maxRetries = 3}) async {
    for (int i = 0; i < maxRetries; i++) {
      try {
        final bytes = await _screenCapture.captureScreen();
        if (bytes != null) return bytes;
      } catch (e) {
        print('Screenshot capture attempt ${i + 1} failed: $e');
      }
      if (i < maxRetries - 1) {
        // Increasing delay between retries: 200ms, 400ms
        await Future.delayed(Duration(milliseconds: 200 * (i + 1)));
      }
    }
    print('All $maxRetries screenshot capture attempts failed');
    return null;
  }

  /// Resolve element ID from the UI tree to (cx, cy) coordinates.
  /// Returns null if the element is not found.
  Map<String, double>? _resolveElementCoordinates(
    int elementId,
    List<Map<String, dynamic>> uiElements,
  ) {
    final element = _findElementById(elementId, uiElements);
    if (element != null) {
      final bounds = element['bounds'] as Map<String, dynamic>?;
      if (bounds != null) {
        return {
          'x': (bounds['cx'] as num).toDouble(),
          'y': (bounds['cy'] as num).toDouble(),
        };
      }
    }
    return null;
  }

  Map<String, dynamic>? _findElementById(
    int elementId,
    List<Map<String, dynamic>> uiElements,
  ) {
    for (final element in uiElements) {
      if (element['id'] == elementId) {
        return element;
      }
    }
    return null;
  }

  Future<_UiSnapshot?> _fetchUiSnapshot() async {
    try {
      final uiTree = await _screenCapture.getUITree();
      if (uiTree == null || uiTree.isEmpty) {
        return null;
      }

      final parsed = jsonDecode(uiTree) as Map<String, dynamic>;
      final elementsJson = parsed['elements'] as List<dynamic>? ?? const [];
      final elements = elementsJson
          .whereType<Map>()
          .map((element) => Map<String, dynamic>.from(element))
          .toList(growable: false);

      final hasFocusedEditable = elements.any(
        (element) => element['editable'] == true && element['focused'] == true,
      );

      return _UiSnapshot(
        rawTree: uiTree,
        packageName: parsed['package'] as String?,
        elements: elements,
        hasFocusedEditable: hasFocusedEditable,
      );
    } catch (e) {
      return null;
    }
  }

  bool _didPackageChange(_UiSnapshot? before, _UiSnapshot? after) {
    if (before?.packageName == null || after?.packageName == null) {
      return false;
    }
    return before!.packageName != after!.packageName;
  }

  bool _didTreeSignatureChange(_UiSnapshot? before, _UiSnapshot? after) {
    final beforeSignature = before?.signature;
    final afterSignature = after?.signature;
    if (beforeSignature == null || afterSignature == null) {
      return false;
    }
    return beforeSignature != afterSignature;
  }

  bool _tapTargetsEditableField(
    AgentAction action,
    _UiSnapshot? beforeSnapshot,
  ) {
    final elementId = action.params['element'] as num?;
    if (elementId == null || beforeSnapshot == null) {
      return false;
    }

    final element = _findElementById(
      elementId.toInt(),
      beforeSnapshot.elements,
    );
    if (element == null) {
      return false;
    }

    return element['editable'] == true ||
        element['focusable'] == true ||
        (element['type']?.toString().contains('EditText') ?? false);
  }

  Duration _readinessTimeoutForAction(AgentAction action) {
    switch (action.type) {
      case 'open_app':
        return _openAppReadyTimeout;
      case 'tap':
        return _tapReadyTimeout;
      case 'type':
        return _typeReadyTimeout;
      case 'swipe':
      case 'back':
      case 'home':
        return _navigationReadyTimeout;
      case 'wait':
        final ms = (action.params['ms'] as num?)?.toInt() ?? 1000;
        return Duration(milliseconds: ms.clamp(0, 10000));
      default:
        return Duration.zero;
    }
  }

  bool _isActionReady(
    AgentAction action,
    _UiSnapshot? beforeSnapshot,
    _UiSnapshot? currentSnapshot,
  ) {
    if (currentSnapshot == null) {
      return false;
    }

    if (beforeSnapshot == null) {
      return true;
    }

    final packageChanged = _didPackageChange(beforeSnapshot, currentSnapshot);
    final treeChanged = _didTreeSignatureChange(
      beforeSnapshot,
      currentSnapshot,
    );

    switch (action.type) {
      case 'open_app':
        final targetPackage = action.params['package'] as String?;
        if (targetPackage != null &&
            targetPackage.isNotEmpty &&
            currentSnapshot.packageName == targetPackage) {
          return true;
        }
        return packageChanged || treeChanged;
      case 'tap':
        final expectsFocusedInput = _tapTargetsEditableField(
          action,
          beforeSnapshot,
        );
        if (expectsFocusedInput && currentSnapshot.hasFocusedEditable) {
          return true;
        }
        return packageChanged || treeChanged;
      case 'type':
      case 'swipe':
      case 'back':
      case 'home':
      case 'wait':
        return packageChanged || treeChanged;
      default:
        return true;
    }
  }

  Future<_UiSnapshot?> _waitForActionReadiness(
    AgentAction action,
    _UiSnapshot? beforeSnapshot,
  ) async {
    final timeout = _readinessTimeoutForAction(action);
    if (timeout == Duration.zero) {
      return beforeSnapshot;
    }

    final canObserveUi = await _screenCapture.isAccessibilityEnabled();
    if (!canObserveUi) {
      return beforeSnapshot;
    }

    _UiSnapshot? latestSnapshot = beforeSnapshot;
    final deadline = DateTime.now().add(timeout);

    while (!_cancelRequested) {
      final currentSnapshot = await _fetchUiSnapshot();
      if (currentSnapshot != null) {
        latestSnapshot = currentSnapshot;
      }

      if (_isActionReady(action, beforeSnapshot, currentSnapshot)) {
        return currentSnapshot;
      }

      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        break;
      }

      await Future.delayed(
        remaining < _uiPollInterval ? remaining : _uiPollInterval,
      );
    }

    return latestSnapshot;
  }

  /// Execute a single agent action.
  Future<_UiSnapshot?> _executeAction(
    AgentAction action,
    _UiSnapshot? beforeSnapshot,
  ) async {
    // Actions that require the accessibility service
    const accessibilityActions = {'tap', 'type', 'swipe', 'back', 'home'};

    if (accessibilityActions.contains(action.type)) {
      final hasAccessibility = await _screenCapture.isAccessibilityEnabled();
      if (!hasAccessibility) {
        _addConversation(
          _tr(
            '⚠️ "${action.type}" 동작을 실행할 수 없습니다 — 접근성 서비스가 꺼져 있습니다. '
                '설정 → 접근성 → Lucy KR에서 켜 주세요.',
            '⚠️ Cannot execute "${action.type}" — accessibility service not enabled. '
                'Please enable it in Settings → Accessibility → Lucy.',
          ),
          false,
        );
        return beforeSnapshot;
      }
    }

    try {
      switch (action.type) {
        case 'open_app':
          final package = action.params['package'] as String? ?? '';
          if (package.isNotEmpty) {
            final success = await _screenCapture.openApp(package);
            if (!success) {
              print('Failed to open app: $package');
            }
          }
          break;

        case 'tap':
          double x, y;
          // Prefer element-based tap (resolve coordinates from UI tree)
          final elementId = action.params['element'] as num?;
          if (elementId != null) {
            final coords = _resolveElementCoordinates(
              elementId.toInt(),
              beforeSnapshot?.elements ?? const [],
            );
            if (coords != null) {
              x = coords['x']!;
              y = coords['y']!;
            } else {
              print(
                'Element $elementId not found in UI tree, falling back to raw coordinates',
              );
              x = (action.params['x'] as num?)?.toDouble() ?? 0;
              y = (action.params['y'] as num?)?.toDouble() ?? 0;
            }
          } else {
            // Fallback to raw coordinates if LLM still provides them
            x = (action.params['x'] as num?)?.toDouble() ?? 0;
            y = (action.params['y'] as num?)?.toDouble() ?? 0;
          }
          await _screenCapture.performTap(x, y);
          break;

        case 'type':
          final text = action.params['text'] as String? ?? '';
          if (text.isNotEmpty) {
            await _screenCapture.performType(text);
          }
          break;

        case 'swipe':
          final startX = (action.params['startX'] as num?)?.toDouble() ?? 0;
          final startY = (action.params['startY'] as num?)?.toDouble() ?? 0;
          final endX = (action.params['endX'] as num?)?.toDouble() ?? 0;
          final endY = (action.params['endY'] as num?)?.toDouble() ?? 0;
          await _screenCapture.performSwipe(startX, startY, endX, endY);
          break;

        case 'back':
          await _screenCapture.pressBack();
          break;

        case 'home':
          await _screenCapture.pressHome();
          break;

        case 'wait':
          break;

        default:
          print('Unknown action type: ${action.type}');
      }
    } catch (e) {
      print('Error executing action ${action.type}: $e');
    }

    return _waitForActionReadiness(action, beforeSnapshot);
  }

  String _trimForTts(String text) {
    // Remove action/emoji markers for cleaner TTS
    String cleaned = text;
    cleaned = cleaned.replaceAll(RegExp(r'⚡.*?\n'), '');
    cleaned = cleaned.trim();
    if (cleaned.length > 300) {
      return '${cleaned.substring(0, 297)}...';
    }
    return cleaned;
  }

  void _setState(AgentState newState) {
    _state = newState;
    notifyListeners();
  }

  Future<bool> capturePreview() async {
    final screenshotBytes = await _captureScreenWithRetry();
    if (screenshotBytes == null) {
      return false;
    }

    _lastScreenshotBytes = screenshotBytes;
    notifyListeners();
    return true;
  }

  void _addConversation(
    String text,
    bool isUser, {
    Uint8List? screenshotBytes,
  }) {
    _conversation.add(
      ConversationEntry(
        text: text,
        isUser: isUser,
        screenshotBytes: screenshotBytes,
      ),
    );
    notifyListeners();
  }

  void clearConversation() {
    _conversation.clear();
    _lastScreenshotBytes = null;
    _isAskingForFurtherHelp = false;
    _aiService.resetChat();
    notifyListeners();
  }

  @override
  void dispose() {
    _voiceService.dispose();
    super.dispose();
  }
}
