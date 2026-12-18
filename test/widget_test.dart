import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:screen_aware_ai/main.dart';

/// The method channel that fronts the Kotlin screen-capture and
/// accessibility services. None of those exist in a test environment, so
/// every widget test has to stand in for them.
const MethodChannel _screenChannel = MethodChannel(
  'com.poc.screen_aware_ai/screen',
);

/// Answer [_screenChannel] calls with canned results.
///
/// [accessibilityEnabled] decides whether the app renders its
/// "Accessibility Required" gate or the main conversation screen.
void _mockScreenChannel({required bool accessibilityEnabled}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_screenChannel, (call) async {
        switch (call.method) {
          case 'isAccessibilityEnabled':
            return accessibilityEnabled;
          case 'getScreenSize':
            return <String, int>{'width': 1080, 'height': 2400};
          case 'vibrateBrief':
            return true;
          case 'requestScreenCapture':
          case 'openApp':
          case 'performTap':
          case 'performType':
          case 'performSwipe':
          case 'pressBack':
          case 'pressHome':
          case 'showStopOverlay':
            return false;
          default:
            return null;
        }
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_screenChannel, null);
  });

  testWidgets('shows the accessibility gate when the service is off', (
    tester,
  ) async {
    _mockScreenChannel(accessibilityEnabled: false);

    await tester.pumpWidget(const LucyApp());
    await tester.pumpAndSettle();

    expect(find.text('접근성 서비스가 필요합니다'), findsOneWidget);
    expect(find.text('설정 열기'), findsOneWidget);
  });

  testWidgets('shows the main screen when accessibility is enabled', (
    tester,
  ) async {
    _mockScreenChannel(accessibilityEnabled: true);

    await tester.pumpWidget(const LucyApp());
    await tester.pumpAndSettle();

    expect(find.text('Lucy KR'), findsOneWidget);
    expect(find.text('접근성 서비스가 필요합니다'), findsNothing);
  });

  testWidgets('shows the Korean text command input bar by default', (
    tester,
  ) async {
    _mockScreenChannel(accessibilityEnabled: true);

    await tester.pumpWidget(const LucyApp());
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('명령어 입력 (예: 카카오톡 열어줘)'), findsOneWidget);
    expect(find.text('KO'), findsOneWidget);
  });

  testWidgets('shows 연속 듣기 and 원격 대기 toggles and persists continuous', (
    tester,
  ) async {
    _mockScreenChannel(accessibilityEnabled: true);

    await tester.pumpWidget(const LucyApp());
    await tester.pumpAndSettle();

    expect(find.text('연속 듣기'), findsOneWidget);
    expect(find.text('원격 대기'), findsOneWidget);

    await tester.tap(find.text('연속 듣기'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('lucy_continuous_listening'), isTrue);

    final chip = tester.widget<FilterChip>(
      find.ancestor(of: find.text('연속 듣기'), matching: find.byType(FilterChip)),
    );
    expect(chip.selected, isTrue);

    // Turn it back off so the preference round-trip is covered too.
    await tester.tap(find.text('연속 듣기'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('lucy_continuous_listening'), isFalse);
  });

  testWidgets('remote bridge settings dialog saves URL, token and standby', (
    tester,
  ) async {
    _mockScreenChannel(accessibilityEnabled: true);

    await tester.pumpWidget(const LucyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('원격 연동'));
    await tester.pumpAndSettle();

    expect(find.text('서버 URL'), findsOneWidget);
    expect(find.text('연동 토큰'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, '서버 URL'),
      'https://lucy-bridge.ccw7282.workers.dev/',
    );
    await tester.enterText(
      find.widgetWithText(TextField, '연동 토큰'),
      'test-bridge-token',
    );

    // Keep standby off for this test (polling is covered by unit tests).
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('bridge_server_url'),
      'https://lucy-bridge.ccw7282.workers.dev',
    );
    expect(prefs.getString('bridge_token'), 'test-bridge-token');
    expect(prefs.getBool('bridge_enabled'), isFalse);
  });
}
