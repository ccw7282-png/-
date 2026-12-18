import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:screen_aware_ai/services/remote_bridge_service.dart';

void main() {
  // Note: no TestWidgetsFlutterBinding here — it installs an HttpOverrides
  // that makes every HttpClient request return 400, and this test exercises
  // the real client against a loopback HttpServer.
  setUp(() {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('normalizeUrl / isValidUrl', () {
    expect(
      RemoteBridgeService.normalizeUrl('  https://lucy-bridge.ccw7282.workers.dev/// '),
      'https://lucy-bridge.ccw7282.workers.dev',
    );
    expect(RemoteBridgeService.isValidUrl('https://example.workers.dev'), isTrue);
    expect(RemoteBridgeService.isValidUrl('http://localhost:8787'), isTrue);
    expect(RemoteBridgeService.isValidUrl(''), isFalse);
    expect(RemoteBridgeService.isValidUrl('not a url'), isFalse);
    expect(RemoteBridgeService.isValidUrl('ftp://example.com'), isFalse);
  });

  test('save / load round-trip persists url, token and enabled flag', () async {
    final service = RemoteBridgeService();
    expect(service.isConfigured, isFalse);

    await service.save(
      serverUrl: 'https://lucy-bridge.ccw7282.workers.dev/',
      token: '  secret-token  ',
      enabled: true,
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('bridge_server_url'), 'https://lucy-bridge.ccw7282.workers.dev');
    expect(prefs.getString('bridge_token'), 'secret-token');
    expect(prefs.getBool('bridge_enabled'), isTrue);

    final reloaded = RemoteBridgeService();
    await reloaded.load();
    expect(reloaded.serverUrl, 'https://lucy-bridge.ccw7282.workers.dev');
    expect(reloaded.token, 'secret-token');
    expect(reloaded.enabled, isTrue);
    expect(reloaded.isConfigured, isTrue);

    await reloaded.setEnabled(false);
    expect((await SharedPreferences.getInstance()).getBool('bridge_enabled'), isFalse);
    service.close();
    reloaded.close();
  });

  test('parseNextResponse handles command / null / error', () {
    final cmd = RemoteBridgeService.parseNextResponse({
      'ok': true,
      'command': {'id': 'abc', 'text': '카카오톡 열어줘', 'createdAt': '2026-12-19T00:00:00Z'},
    });
    expect(cmd, isNotNull);
    expect(cmd!.id, 'abc');
    expect(cmd.text, '카카오톡 열어줘');

    expect(
      RemoteBridgeService.parseNextResponse({'ok': true, 'command': null}),
      isNull,
    );
    expect(
      RemoteBridgeService.parseNextResponse({'ok': true}),
      isNull,
    );
    expect(
      () => RemoteBridgeService.parseNextResponse({'ok': false, 'error': 'unauthorized'}),
      throwsA(isA<RemoteBridgeException>()),
    );
  });

  test('buildResultPayload includes id, status, reply, steps, finishedAt', () {
    final payload = RemoteBridgeService.buildResultPayload(
      id: 'cmd-1',
      status: 'done',
      reply: '열었습니다.',
      steps: [
        {'step': 1, 'actions': ['open_app: com.kakao.talk'], 'speak': '열었습니다.'},
      ],
      finishedAt: DateTime.utc(2026, 12, 19, 0, 0, 5),
    );
    expect(payload['id'], 'cmd-1');
    expect(payload['status'], 'done');
    expect(payload['reply'], '열었습니다.');
    expect((payload['steps'] as List).length, 1);
    expect(payload['finishedAt'], '2026-12-19T00:00:05.000Z');
  });

  test('HTTP client talks to bridge endpoints with Bearer auth', () async {
    final requests = <Map<String, dynamic>>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      requests.add({
        'method': request.method,
        'path': request.uri.path,
        'auth': request.headers.value(HttpHeaders.authorizationHeader),
        'body': body,
      });

      if (request.headers.value(HttpHeaders.authorizationHeader) != 'Bearer tok') {
        request.response.statusCode = 401;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'ok': false, 'error': 'unauthorized'}));
        await request.response.close();
        return;
      }

      request.response.headers.contentType = ContentType.json;
      if (request.uri.path == '/api/next') {
        final n = requests.where((r) => r['path'] == '/api/next').length;
        if (n == 1) {
          request.response.write(jsonEncode({
            'ok': true,
            'command': {'id': 'c1', 'text': '설정 열어줘', 'createdAt': '2026-12-19T00:00:00Z'},
            'pending': 0,
          }));
        } else {
          request.response.write(jsonEncode({'ok': true, 'command': null, 'pending': 0}));
        }
      } else if (request.uri.path == '/api/result') {
        request.response.write(jsonEncode({'ok': true, 'id': 'c1', 'status': 'done'}));
      } else {
        request.response.write(jsonEncode({'ok': true, 'now': 'x'}));
      }
      await request.response.close();
    });

    final service = RemoteBridgeService();
    final url = 'http://127.0.0.1:${server.port}';
    await service.save(serverUrl: url, token: 'tok', enabled: true);

    final first = await service.fetchNext();
    expect(first, isNotNull);
    expect(first!.id, 'c1');
    expect(first.text, '설정 열어줘');

    final second = await service.fetchNext();
    expect(second, isNull);

    final result = await service.postResult(
      id: 'c1',
      status: 'done',
      reply: '설정을 열었습니다.',
      steps: [
        {'step': 1, 'actions': ['open_app: com.android.settings'], 'speak': '설정을 열었습니다.'},
      ],
    );
    expect(result['ok'], isTrue);

    final nextReq = requests.firstWhere((r) => r['path'] == '/api/next');
    expect(nextReq['method'], 'GET');
    expect(nextReq['auth'], 'Bearer tok');

    final resultReq = requests.firstWhere((r) => r['path'] == '/api/result');
    expect(resultReq['method'], 'POST');
    final sent = jsonDecode(resultReq['body'] as String) as Map<String, dynamic>;
    expect(sent['id'], 'c1');
    expect(sent['status'], 'done');
    expect(sent['reply'], '설정을 열었습니다.');
    expect((sent['steps'] as List).length, 1);
    expect(sent.containsKey('finishedAt'), isTrue);

    // Wrong token → RemoteBridgeException with the HTTP status.
    await expectLater(
      service.fetchStatusWith(serverUrl: url, token: 'wrong'),
      throwsA(
        isA<RemoteBridgeException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', 'unauthorized'),
      ),
    );

    service.close();
    await server.close(force: true);
  });
}
