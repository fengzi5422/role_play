import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// Only keep the token in memory. Replacing a session also replaces its clients.
class Session {
  Session(this.userId, this.username, this._token);

  final String userId;
  final String username;
  final String _token;
  static String get userIdOrEmpty => current?.userId ?? '';
  static Session? _current;
  static final _changes = StreamController<Session?>.broadcast();
  static Stream<Session?> get changes => _changes.stream;
  static Session? get current => _current;
  static set current(Session? account) {
    _current = account;
    _changes.add(account);
  }

  Map<String, String> get headers => {'Authorization': 'Bearer $_token'};

  static Future<Session> authenticate(
    String username,
    String password, {
    bool register = false,
    http.Client? transport,
  }) async {
    final client = transport ?? http.Client();
    try {
      final endpoint = register ? 'register' : 'login';
      final url = Uri.parse('${ApiConfig.baseUrl}/api/auth/$endpoint');
      final response = await client
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw FormatException(switch (response.statusCode) {
          401 => '账号或密码错误',
          403 => '当前服务仅支持受邀账号登录',
          409 => '用户名已存在，请直接登录',
          422 => '请检查用户名和密码长度',
          _ => '暂时无法登录，请稍后重试',
        });
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map ||
          data['token'] is! String ||
          data['token'].isEmpty ||
          data['user_id'] is! String ||
          data['username'] is! String) {
        throw const FormatException('服务未返回有效的账号信息');
      }
      return Session(data['user_id'], data['username'], data['token']);
    } finally {
      if (transport == null) client.close();
    }
  }
}

class SessionClient extends http.BaseClient {
  SessionClient({http.Client? transport})
    : _transport = transport ?? http.Client(),
      _session = Session.current;
  final http.Client _transport;
  final Session? _session;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final account = _session;
    if (account == null ||
        account != Session.current ||
        request.url.origin != Uri.parse(ApiConfig.baseUrl).origin) {
      throw http.ClientException('请重新登录');
    }
    request.headers.addAll(account.headers);
    request.followRedirects = false;
    final response = await _transport.send(request);
    if (response.statusCode == 401 && account == Session.current) {
      Session.current = null;
    }
    return response;
  }

  @override
  void close() => _transport.close();
}
