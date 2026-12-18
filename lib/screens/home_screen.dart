import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/agent_controller.dart';
import '../services/remote_bridge_service.dart';

class HomeScreen extends StatefulWidget {
  final AgentController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _commandController = TextEditingController();
  final TextEditingController _bridgeUrlController = TextEditingController();
  final TextEditingController _bridgeTokenController = TextEditingController();

  bool _isAccessibilityEnabled = false;
  bool _isCheckingAccessibility = true;

  bool get _isKo => widget.controller.currentLang == 'ko';
  String _tr(String ko, String en) => _isKo ? ko : en;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    widget.controller.addListener(_onControllerUpdate);
    _loadApiKey();

    _checkAccessibility();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAccessibility();
    }
  }

  Future<void> _checkAccessibility() async {
    if (mounted && !_isCheckingAccessibility) {
      setState(() => _isCheckingAccessibility = true);
    }

    final isEnabled = await widget.controller.screenCapture
        .isAccessibilityEnabled();

    if (mounted) {
      setState(() {
        _isAccessibilityEnabled = isEnabled;
        _isCheckingAccessibility = false;
      });
    }
  }

  Future<void> _loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString('gemini_api_key');
    if (key != null && key.isNotEmpty) {
      _apiKeyController.text = key;
      widget.controller.configureAi(key);
    }
  }

  Future<void> _saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gemini_api_key', key);
    widget.controller.configureAi(key);
  }

  void _onControllerUpdate() {
    setState(() {});
    if (widget.controller.isActive &&
        widget.controller.state == AgentState.listening) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }

    // Scroll to bottom on new messages
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    _scrollController.dispose();
    _apiKeyController.dispose();
    _commandController.dispose();
    _bridgeUrlController.dispose();
    _bridgeTokenController.dispose();
    widget.controller.removeListener(_onControllerUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_isCheckingAccessibility) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (!_isAccessibilityEnabled) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(_tr('권한 필요', 'Access Required')),
          backgroundColor: colorScheme.surface,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.accessibility_new,
                  size: 72,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  _tr('접근성 서비스가 필요합니다', 'Accessibility Required'),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  _tr(
                    '이 앱을 사용하려면 Lucy KR 접근성 서비스를 켜야 합니다.\n\n'
                        '설정 → 접근성 → Lucy KR → 사용 켜기',
                    'To use this app, you must enable the Lucy accessibility service.\n\n'
                        'Go to Settings → Accessibility → Lucy → Enable',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface.withOpacity(0.7),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: () => widget.controller.screenCapture
                      .openAccessibilitySettings(),
                  icon: const Icon(Icons.settings),
                  label: Text(_tr('설정 열기', 'Open Settings')),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.controller.isActive
                    ? Colors.greenAccent
                    : Colors.grey,
                boxShadow: widget.controller.isActive
                    ? [
                        BoxShadow(
                          color: Colors.greenAccent.withOpacity(0.5),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Lucy KR'),
          ],
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
        actions: [
          _buildLanguageToggle(),
          IconButton(
            icon: Icon(
              widget.controller.remoteBridge.enabled &&
                      widget.controller.remoteBridge.isConfigured
                  ? Icons.cloud_done
                  : Icons.cloud_outlined,
            ),
            tooltip: _tr('원격 연동', 'Remote bridge'),
            onPressed: () => _showRemoteBridgeDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: _tr('Gemini API 키', 'API Key'),
            onPressed: () => _showApiKeyDialog(context),
          ),
          if (widget.controller.conversation.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: _tr('대화 지우기', 'Clear conversation'),
              onPressed: () => widget.controller.clearConversation(),
            ),
        ],
      ),
      body: Column(
        children: [
          // Status bar
          _buildStatusBar(colorScheme),

          // Mode toggles: continuous listening + remote standby
          _buildModeToggles(colorScheme),

          // Conversation list
          Expanded(
            child: widget.controller.conversation.isEmpty
                ? _buildEmptyState(colorScheme)
                : _buildConversationList(colorScheme),
          ),

          // Current transcript
          if (widget.controller.currentTranscript?.isNotEmpty == true)
            _buildTranscriptBar(colorScheme),

          // Bottom bar with text input and mic button
          _buildBottomBar(colorScheme),
        ],
      ),
    );
  }

  Widget _buildStatusBar(ColorScheme colorScheme) {
    final stateIcon = _getStateIcon();
    final statusColor = _getStatusColor();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        border: Border(bottom: BorderSide(color: statusColor.withOpacity(0.3))),
      ),
      child: Row(
        children: [
          Icon(stateIcon, size: 16, color: statusColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.controller.statusMessage,
              style: TextStyle(
                color: statusColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (!widget.controller.aiService.isConfigured)
            TextButton.icon(
              onPressed: () => _showApiKeyDialog(context),
              icon: Icon(Icons.warning_amber, size: 16, color: Colors.amber),
              label: Text(
                _tr('API 키 설정', 'Set API Key'),
                style: TextStyle(color: Colors.amber, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildModeToggles(ColorScheme colorScheme) {
    final continuous = widget.controller.continuousListening;
    final bridge = widget.controller.remoteBridge;
    final remoteOn = bridge.enabled && bridge.isConfigured;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilterChip(
            avatar: Icon(
              Icons.all_inclusive,
              size: 18,
              color: continuous
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
            label: Text(_tr('연속 듣기', 'Continuous')),
            selected: continuous,
            onSelected: (v) => widget.controller.setContinuousListening(v),
            tooltip: _tr(
              '말이 끝나거나 시간이 초과돼도 마이크를 자동으로 다시 켭니다',
              'Automatically reopens the mic after timeouts and completed tasks',
            ),
          ),
          FilterChip(
            avatar: Icon(
              remoteOn ? Icons.cloud_done : Icons.cloud_outlined,
              size: 18,
              color: remoteOn
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
            label: Text(_tr('원격 대기', 'Remote standby')),
            selected: remoteOn,
            onSelected: (v) async {
              if (v && !widget.controller.remoteBridge.isConfigured) {
                _showRemoteBridgeDialog(context);
                return;
              }
              await widget.controller.setRemoteStandby(v);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.visibility,
              size: 72,
              color: colorScheme.primary.withOpacity(0.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationList(ColorScheme colorScheme) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: widget.controller.conversation.length,
      itemBuilder: (context, index) {
        final entry = widget.controller.conversation[index];
        return _buildConversationBubble(entry, colorScheme);
      },
    );
  }

  Widget _buildConversationBubble(
    ConversationEntry entry,
    ColorScheme colorScheme,
  ) {
    final isUser = entry.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isUser
              ? colorScheme.primary.withOpacity(0.2)
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isUser
                ? const Radius.circular(16)
                : const Radius.circular(4),
            bottomRight: isUser
                ? const Radius.circular(4)
                : const Radius.circular(16),
          ),
          border: Border.all(
            color: isUser
                ? colorScheme.primary.withOpacity(0.3)
                : colorScheme.outline.withOpacity(0.1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isUser ? Icons.person : Icons.smart_toy,
                  size: 14,
                  color: isUser ? colorScheme.primary : colorScheme.secondary,
                ),
                const SizedBox(width: 6),
                Text(
                  isUser ? _tr('나', 'You') : 'Lucy',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isUser ? colorScheme.primary : colorScheme.secondary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${entry.timestamp.hour.toString().padLeft(2, '0')}:${entry.timestamp.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 10,
                    color: colorScheme.onSurface.withOpacity(0.4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Screenshot preview
            if (entry.screenshotBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  entry.screenshotBytes!,
                  height: 120,
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stackTrace) => Container(
                    height: 60,
                    color: Colors.grey[800],
                    child: const Center(
                      child: Icon(Icons.broken_image, size: 24),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            SelectableText(
              entry.text,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurface,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTranscriptBar(ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.primary.withOpacity(0.05),
        border: Border(
          top: BorderSide(color: colorScheme.primary.withOpacity(0.2)),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.controller.currentTranscript ?? '',
              style: TextStyle(
                color: colorScheme.primary,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(color: colorScheme.outline.withOpacity(0.1)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Typed command input (silent alternative to the microphone)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commandController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submitTextCommand(),
                      decoration: InputDecoration(
                        hintText: _tr(
                          '명령어 입력 (예: 카카오톡 열어줘)',
                          'Type a command',
                        ),
                        prefixIcon: const Icon(Icons.keyboard, size: 20),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _commandController,
                    builder: (context, value, _) {
                      final canSend = value.text.trim().isNotEmpty;
                      return IconButton.filled(
                        onPressed: canSend ? _submitTextCommand : null,
                        icon: const Icon(Icons.send),
                        tooltip: _tr('명령 보내기', 'Send command'),
                      );
                    },
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Left area: Screenshot button
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: widget.controller.isActive
                          ? IconButton(
                              onPressed: _manualCapture,
                              icon: const Icon(Icons.camera_alt_outlined),
                              tooltip: _tr('지금 화면 캡처', 'Capture screen now'),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),

                  // Main mic button
                  ScaleTransition(
                    scale: widget.controller.state == AgentState.listening
                        ? _pulseAnimation
                        : const AlwaysStoppedAnimation(1.0),
                    child: GestureDetector(
                      onTap: () => widget.controller.toggleAgent(),
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: widget.controller.isActive
                                ? [Colors.redAccent, Colors.red[700]!]
                                : [colorScheme.primary, colorScheme.tertiary],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (widget.controller.isActive
                                          ? Colors.redAccent
                                          : colorScheme.primary)
                                      .withOpacity(0.4),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          widget.controller.isActive ? Icons.stop : Icons.mic,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ),

                  // Right area: spacer for layout balance
                  const Expanded(child: SizedBox.shrink()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submitTextCommand() {
    final text = _commandController.text.trim();
    if (text.isEmpty) return;
    _commandController.clear();
    widget.controller.submitTextCommand(text);
  }

  IconData _getStateIcon() {
    switch (widget.controller.state) {
      case AgentState.idle:
        return Icons.mic_off;
      case AgentState.listening:
        return Icons.mic;
      case AgentState.capturing:
        return Icons.camera;
      case AgentState.analyzing:
        return Icons.psychology;
      case AgentState.speaking:
        return Icons.volume_up;
      case AgentState.waitingConfirmation:
        return Icons.help_outline;
      case AgentState.executingAction:
        return Icons.flash_on;
    }
  }

  Color _getStatusColor() {
    switch (widget.controller.state) {
      case AgentState.idle:
        return Colors.grey;
      case AgentState.listening:
        return Colors.greenAccent;
      case AgentState.capturing:
        return Colors.amber;
      case AgentState.analyzing:
        return Colors.blue;
      case AgentState.speaking:
        return Colors.purple;
      case AgentState.waitingConfirmation:
        return Colors.orange;
      case AgentState.executingAction:
        return Colors.cyan;
    }
  }

  static const Map<String, String> _langBadges = {
    'ko': 'KO',
    'en': 'EN',
    'ja': 'JA',
    'ar': 'AR',
  };

  Widget _buildLanguageToggle() {
    final current = widget.controller.currentLang;
    return PopupMenuButton<String>(
      tooltip: _tr('입력 / 응답 언어', 'Input / reply language'),
      initialValue: current,
      onSelected: (lang) => widget.controller.setLanguage(lang),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'ko', child: Text('한국어')),
        PopupMenuItem(value: 'en', child: Text('English')),
        PopupMenuItem(value: 'ja', child: Text('日本語')),
        PopupMenuItem(value: 'ar', child: Text('العربية')),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language, size: 18),
            const SizedBox(width: 4),
            Text(
              _langBadges[current] ?? 'KO',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  void _showApiKeyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_tr('Gemini API 키', 'Gemini API Key')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _tr(
                '실제 AI 화면 분석을 사용하려면 Google Gemini API 키를 입력하세요.',
                'Enter your Google Gemini API key to enable real AI vision analysis.',
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _apiKeyController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'AIza...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.key),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_tr('취소', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              final key = _apiKeyController.text.trim();
              if (key.isNotEmpty) {
                _saveApiKey(key);
              }
              Navigator.pop(ctx);
            },
            child: Text(_tr('저장', 'Save')),
          ),
        ],
      ),
    );
  }

  void _showRemoteBridgeDialog(BuildContext context) {
    final bridge = widget.controller.remoteBridge;
    _bridgeUrlController.text = bridge.serverUrl;
    _bridgeTokenController.text = bridge.token;
    var enabled = bridge.enabled;
    var testing = false;
    String? testResult;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(_tr('원격 연동', 'Remote Bridge')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr(
                    'Jelly가 보낸 명령을 받아 실행합니다. 서버 URL과 연동 토큰은 이 기기에만 저장됩니다.',
                    'Receives commands from Jelly. URL and token are stored on this device only.',
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bridgeUrlController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: '서버 URL',
                    hintText: 'https://lucy-bridge.ccw7282.workers.dev',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bridgeTokenController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: '연동 토큰',
                    hintText: 'BRIDGE_TOKEN',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.key),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_tr('원격 대기', 'Remote standby')),
                  subtitle: Text(
                    _tr(
                      '3초마다 명령 확인 (접근성 + 화면 캡처 필요)',
                      'Poll every 3s (needs accessibility + screen capture)',
                    ),
                    style: const TextStyle(fontSize: 11),
                  ),
                  value: enabled,
                  onChanged: (v) => setDialogState(() => enabled = v),
                ),
                if (testResult != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      testResult!,
                      style: TextStyle(
                        fontSize: 12,
                        color: testResult!.startsWith('✅')
                            ? Colors.greenAccent
                            : Colors.orangeAccent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: testing
                  ? null
                  : () async {
                      setDialogState(() {
                        testing = true;
                        testResult = null;
                      });
                      try {
                        await widget.controller.testRemoteBridgeWith(
                          _bridgeUrlController.text.trim(),
                          _bridgeTokenController.text.trim(),
                        );
                        setDialogState(() {
                          testing = false;
                          testResult = '✅ 연결 성공';
                        });
                      } catch (e) {
                        final msg = e.toString().replaceFirst(
                          'RemoteBridgeException: ',
                          '',
                        );
                        setDialogState(() {
                          testing = false;
                          testResult = '❌ $msg';
                        });
                      }
                    },
              child: Text(
                testing ? _tr('확인 중...', 'Testing...') : _tr('연결 테스트', 'Test'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_tr('취소', 'Cancel')),
            ),
            FilledButton(
              onPressed: () async {
                final url = _bridgeUrlController.text.trim();
                final token = _bridgeTokenController.text.trim();
                if (enabled &&
                    (!RemoteBridgeService.isValidUrl(url) || token.isEmpty)) {
                  setDialogState(
                    () => testResult = '❌ 서버 URL과 연동 토큰을 확인하세요',
                  );
                  return;
                }
                Navigator.pop(ctx);
                await widget.controller.saveRemoteBridgeConfig(
                  serverUrl: url,
                  token: token,
                  enabled: enabled,
                );
              },
              child: Text(_tr('저장', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _manualCapture() async {
    final captured = await widget.controller.capturePreview();
    if (captured && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_tr('화면을 캡처했습니다', 'Screenshot captured'))),
      );
    }
  }
}
