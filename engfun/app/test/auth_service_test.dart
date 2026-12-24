import 'dart:async';
import 'dart:convert';

import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late SessionTokens tokens;
  setUp(() => tokens = SessionTokens());
  AuthService service(ApiTransport transport) => AuthService(ApiClient(
      baseUrl: 'https://example.test', tokens: tokens, transport: transport));

  test('register does not assume tokens; login installs both', () async {
    final auth = service((method, uri, headers, body) async {
      expect(headers.containsKey('Authorization'), isFalse);
      expect(method, 'POST');
      if (uri.path.endsWith('/register')) {
        expect(jsonDecode(body!)['nickname'], 'Learner');
        return const ApiResponse(201, '{"id":"1"}');
      }
      return const ApiResponse(200,
          '{"access_token":"a","refresh_token":"r"}');
    });
    await auth.register('a@example.test', 'password1234', 'Learner');
    expect(tokens.accessToken, isNull);
    await auth.login('a@example.test', 'password1234');
    expect(tokens.accessToken, 'a');
    expect(tokens.refreshToken, 'r');
  });

  test('concurrent refresh shares one rotation', () async {
    tokens.refreshToken = 'old';
    var calls = 0;
    final response = Completer<ApiResponse>();
    final auth = service((method, uri, headers, body) {
      calls++;
      expect(jsonDecode(body!)['refresh_token'], 'old');
      return response.future;
    });
    final first = auth.refresh();
    final second = auth.refresh();
    response.complete(const ApiResponse(200,
        '{"access_token":"new-a","refresh_token":"new-r"}'));
    await Future.wait([first, second]);
    expect(calls, 1);
    expect(tokens.refreshToken, 'new-r');
  });

  test('failed refresh clears potentially rotated credentials', () async {
    tokens.accessToken = 'a';
    tokens.refreshToken = 'r';
    final auth = service((_, __, ___, ____) async =>
        const ApiResponse(503, ''));
    await expectLater(auth.refresh(), throwsA(isA<ApiException>()));
    expect(tokens.accessToken, isNull);
    expect(tokens.refreshToken, isNull);
  });

  test('logout clears local credentials even on server failure', () async {
    tokens.accessToken = 'a';
    tokens.refreshToken = 'r';
    final auth = service((_, uri, __, body) async {
      expect(uri.path, '/api/v1/auth/logout');
      expect(jsonDecode(body!)['refresh_token'], 'r');
      return const ApiResponse(500, '');
    });
    await expectLater(auth.logout(), throwsA(isA<ApiException>()));
    expect(tokens.accessToken, isNull);
    expect(tokens.refreshToken, isNull);
  });

  test('profile GET and PATCH use authenticated API', () async {
    tokens.accessToken = 'a';
    final auth = service((method, uri, headers, body) async {
      expect(uri.path, '/api/v1/users/me');
      expect(headers['Authorization'], 'Bearer a');
      if (method == 'PATCH') {
        expect(jsonDecode(body!)['nickname'], 'New');
      }
      return ApiResponse(200, jsonEncode({
        'id': '1', 'email': 'a@example.test',
        'nickname': method == 'PATCH' ? 'New' : 'Old',
        'level': 'B1', 'timezone': 'UTC',
      }));
    });
    expect((await auth.profile()).nickname, 'Old');
    expect((await auth.updateProfile(
        nickname: 'New', level: 'B1', timezone: 'UTC')).nickname, 'New');
  });

  test('invalid token response does not install partial credentials', () async {
    final auth = service((_, __, ___, ____) async =>
        const ApiResponse(200, '{"access_token":"a"}'));
    await expectLater(auth.login('a@example.test', 'password1234'),
        throwsA(isA<ApiException>()));
    expect(tokens.accessToken, isNull);
  });
}
