// Run with dart run tool/check_session.dart after flutter pub get.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../lib/config/api_config.dart';
import '../lib/models/chat_message.dart';
import '../lib/models/group.dart';
import '../lib/services/session.dart';

void check(bool ok, String label) {
  if (!ok) throw StateError(label);
}

Future<void> main() async {
  final login = MockClient((req) async {
    check(req.url.path == '/api/auth/login', 'Login route');
    return http.Response(
      jsonEncode({
        'token': 'synthetic',
        'username': 'sample',
        'user_id': 'test_a',
      }),
      200,
    );
  });
  final account = await Session.authenticate(
    'sample',
    'test-only',
    transport: login,
  );
  Session.current = account;
  final url = Uri.parse('${ApiConfig.baseUrl}/api/characters');
  int requests = 0;
  final client = SessionClient(
    transport: MockClient((request) async {
      requests++;
      check(
        request.headers['authorization'] == 'Bearer synthetic',
        'Bearer header',
      );
      check(!request.url.queryParameters.containsKey('token'), 'Private URL');
      return http.Response('[]', 200);
    }),
  );
  await client.get(url);
  for (final target in [Uri.parse('https://other.invalid/path'), url]) {
    if (target == url) Session.current = null;
    try {
      await client.get(target);
      throw StateError('Stale or foreign request');
    } on http.ClientException {
      check(requests == 1, 'Request must not reach the network');
    }
  }
  Session.current = account;
  final expired = SessionClient(
    transport: MockClient((req) async => http.Response('', 401)),
  );
  await expired.get(url);
  check(Session.current == null, 'Expired token');
  final role = Character.fromJson({
    'id': 'ch',
    'card_json': {'raw_content': 'sample'},
  });
  check(
    role.characterId == 'ch' && role.rawContent == 'sample',
    'Current card',
  );
  check(
    Character.fromJson({'character_id': 'old'}).characterId == 'old',
    'Legacy card',
  );
  check(GroupInfo.fromJson({'id': 'g'}).groupId == 'g', 'Group ID');
  client.close();
  expired.close();
  login.close();
  print('PASS login, bearer, origin, logout, expiry, role and group data');
}
