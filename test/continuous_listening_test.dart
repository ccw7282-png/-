import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:screen_aware_ai/services/agent_controller.dart';
import 'package:screen_aware_ai/services/remote_bridge_service.dart';

const MethodChannel _screenChannel = MethodChannel(
  'com.poc.screen_aware_ai/screen',
);

void _mockScreenChannel() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_screenChannel, (call) async {
        switch (call.method) {
          case 'isAccessibilityEnabled':
            return true;
          case 'requestScreenCapture':
          case 'showStopOverlay':
            return false;
          case 'vibrateBrief':
            return true;
          default:
            return null;
        }
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    _mockScreenChannel();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_screenChannel, null);
  });

  test('continuous restart backoff starts at 600ms and caps at 3s', () {
    expect(
      AgentController.continuousRestartDelay(0),
      const Duration(milliseconds: 600),
    );
    expect(
      AgentController.continuousRestartDelay(2),
      const Duration(milliseconds: 600),
    );
    expect(
      AgentController.continuousRestartDelay(3),
      const Duration(milliseconds: 1500),
    );
    expect(
      AgentController.continuousRestartDelay(5),
      const Duration(milliseconds: 1500),
    );
    expect(
      AgentController.continuousRestartDelay(6),
      const Duration(milliseconds: 3000),
    );
    expect(
      AgentController.continuousRestartDelay(50),
      const Duration(milliseconds: 3000),
    );
  });

  test('continuous listening toggle persists in shared_preferences', () async {
    final controller = AgentController();
    expect(controller.continuousListening, isFalse);

    await controller.setContinuousListening(true);
    expect(controller.continuousListening, isTrue);
    expect(
      (await SharedPreferences.getInstance()).getBool('lucy_continuous_listening'),
      isTrue,
    );

    await controller.setContinuousListening(false);
    expect(controller.continuousListening, isFalse);
    expect(
      (await SharedPreferences.getInstance()).getBool('lucy_continuous_listening'),
      isFalse,
    );
    controller.dispose();
  });

  test('stopAgent cancels any pending restart and returns to idle', () async {
    final controller = AgentController();
    await controller.setContinuousListening(true);
    await controller.stopAgent();
    expect(controller.isActive, isFalse);
    expect(controller.state, AgentState.idle);
    controller.dispose();
  });

  test('remote bridge config is stored under the bridge_* prefs keys', () async {
    final controller = AgentController();
    await controller.saveRemoteBridgeConfig(
      serverUrl: 'https://lucy-bridge.ccw7282.workers.dev/',
      token: 'tok-123',
      enabled: false,
    );

    expect(controller.remoteBridge.isConfigured, isTrue);
    expect(controller.remoteBridge.enabled, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString(RemoteBridgeService.serverUrlKey),
      'https://lucy-bridge.ccw7282.workers.dev',
    );
    expect(prefs.getString(RemoteBridgeService.tokenKey), 'tok-123');
    expect(prefs.getBool(RemoteBridgeService.enabledKey), isFalse);
    controller.dispose();
  });
}
