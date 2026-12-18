import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// A command queued on the Lucy BRIDGE Worker waiting for Lucy KR to run it.
class BridgeCommand {
  final String id;
  final String text;
  final String? createdAt;

  const BridgeCommand({required this.id, required this.text, this.createdAt});

  factory BridgeCommand.fromJson(Map<String, dynamic> json) => BridgeCommand(
    id: json['id']?.toString() ?? '',
    text: json['text']?.toString() ?? '',
    createdAt: json['createdAt']?.toString(),
  );
}

class RemoteBridgeException implements Exception {
  final int? statusCode;
  final String message;

  const RemoteBridgeException({this.statusCode, required this.message});

  @override
  String toString() =>
      statusCode == null ? 'RemoteBridgeException: $message'
                         : 'RemoteBridgeException($statusCode): $message';
}

/// Client for the Jelly ↔ Lucy KR remote bridge (Cloudflare Worker).
///
/// Config (server URL, bearer token, standby toggle) lives in
/// `shared_preferences` on the device — never in the APK or the repo.
class RemoteBridgeService {
  static const String serverUrlKey = 'bridge_server_url';
  static const String tokenKey = 'bridge_token';
  static const String enabledKey = 'bridge_enabled';

  static const Duration requestTimeout = Duration(seconds: 12);

  String _serverUrl = '';
  String _token = '';
  bool _enabled = false;
  HttpClient? _client;

  String get serverUrl => _serverUrl;
  String get token => _token;
  bool get enabled => _enabled;

  static String normalizeUrl(String raw) {
    var u = raw.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  static bool isValidUrl(String raw) {
    final u = Uri.tryParse(normalizeUrl(raw));
    return u != null &&
        (u.scheme == 'https' || u.scheme == 'http') &&
        u.host.isNotEmpty;
  }

  String get normalizedUrl => normalizeUrl(_serverUrl);
  bool get isConfigured =>
      normalizedUrl.isNotEmpty && _token.trim().isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _serverUrl = prefs.getString(serverUrlKey) ?? '';
    _token = prefs.getString(tokenKey) ?? '';
    _enabled = prefs.getBool(enabledKey) ?? false;
  }

  Future<void> save({
    required String serverUrl,
    required String token,
    required bool enabled,
  }) async {
    _serverUrl = normalizeUrl(serverUrl);
    _token = token.trim();
    _enabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(serverUrlKey, _serverUrl);
    await prefs.setString(tokenKey, _token);
    await prefs.setBool(enabledKey, _enabled);
  }

  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(enabledKey, enabled);
  }

  static Map<String, dynamic> buildResultPayload({
    required String id,
    required String status,
    String reply = '',
    List<Map<String, dynamic>> steps = const [],
    DateTime? finishedAt,
  }) => {
    'id': id,
    'status': status,
    'reply': reply,
    'steps': steps,
    'finishedAt': (finishedAt ?? DateTime.now()).toUtc().toIso8601String(),
  };

  static BridgeCommand? parseNextResponse(Map<String, dynamic> json) {
    if (json['ok'] == false) {
      throw RemoteBridgeException(
        message: json['error']?.toString() ?? 'bridge error',
      );
    }
    final cmd = json['command'];
    if (cmd is! Map) return null;
    final command = BridgeCommand.fromJson(Map<String, dynamic>.from(cmd));
    if (command.id.isEmpty || command.text.trim().isEmpty) return null;
    return command;
  }

  Future<BridgeCommand?> fetchNext() async {
    final res = await _request('GET', '/api/next');
    return parseNextResponse(res);
  }

  Future<Map<String, dynamic>> postResult({
    required String id,
    required String status,
    String reply = '',
    List<Map<String, dynamic>> steps = const [],
    DateTime? finishedAt,
  }) async {
    return _request(
      'POST',
      '/api/result',
      body: buildResultPayload(
        id: id,
        status: status,
        reply: reply,
        steps: steps,
        finishedAt: finishedAt,
      ),
    );
  }

  Future<Map<String, dynamic>> fetchStatus() async {
    return _request('GET', '/api/status');
  }

  /// Connectivity check with values typed in the dialog (not yet saved).
  Future<Map<String, dynamic>> fetchStatusWith({
    required String serverUrl,
    required String token,
  }) async {
    return _request(
      'GET',
      '/api/status',
      urlOverride: normalizeUrl(serverUrl),
      tokenOverride: token.trim(),
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? urlOverride,
    String? tokenOverride,
  }) async {
    final url = urlOverride ?? normalizedUrl;
    final tok = (tokenOverride ?? _token).trim();
    if (url.isEmpty || tok.isEmpty) {
      throw const RemoteBridgeException(message: '원격 연동이 설정되지 않았습니다.');
    }
    final uri = Uri.parse('$url$path');
    final client = _client ??= HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.openUrl(method, uri).timeout(requestTimeout);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $tok');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(requestTimeout);
      final text = await response.transform(utf8.decoder).join().timeout(
        requestTimeout,
      );
      Map<String, dynamic> decoded = <String, dynamic>{};
      if (text.trim().isNotEmpty) {
        try {
          final raw = jsonDecode(text);
          if (raw is Map) decoded = Map<String, dynamic>.from(raw);
        } catch (_) {
          // Non-JSON body: fall through to HTTP status handling below.
        }
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw RemoteBridgeException(
          statusCode: response.statusCode,
          message: decoded['error']?.toString() ?? 'HTTP ${response.statusCode}',
        );
      }
      return decoded;
    } on RemoteBridgeException {
      rethrow;
    } on TimeoutException {
      throw const RemoteBridgeException(message: '서버 응답 시간 초과');
    } catch (e) {
      throw RemoteBridgeException(message: '연결 실패: $e');
    }
  }

  void close() {
    _client?.close(force: true);
    _client = null;
  }
}
