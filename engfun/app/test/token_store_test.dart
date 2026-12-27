import 'dart:convert';

import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/auth_service.dart';
import 'package:engfun/data/token_store.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStore implements TokenStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String token) async { value = token; }
  @override
  Future<void> clear() async { value = null; }
}

void main() {
  test('login persists refresh only; restart rotates; logout clears', () async {
    final store = MemoryStore();
    AuthService create() => AuthService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens(),
      transport: (method, uri, headers, body) async {
        if (uri.path.endsWith('/login')) {
          return const ApiResponse(200, '{"access_token":"a","refresh_token":"r"}');
        }
        if (uri.path.endsWith('/refresh')) {
          expect(jsonDecode(body!)['refresh_token'], 'r');
          return const ApiResponse(200, '{"access_token":"b","refresh_token":"s"}');
        }
        expect(jsonDecode(body!)['refresh_token'], 's');
        return const ApiResponse(204, '');
      },
    ), store: store);
    await create().login('a@example.test', 'password1234');
    expect(store.value, 'r');
    final restored = create();
    await restored.restore();
    expect(restored.api.tokens.accessToken, 'b');
    expect(store.value, 's');
    await restored.logout();
    expect(store.value, isNull);
    expect(restored.api.tokens.accessToken, isNull);
  });

  test('failed restore removes stale refresh credential', () async {
    final store = MemoryStore()..value = 'old';
    final auth = AuthService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens(),
      transport: (_, __, ___, ____) async => const ApiResponse(401, ''),
    ), store: store);
    await expectLater(auth.restore(), throwsA(isA<ApiException>()));
    expect(store.value, isNull);
    expect(auth.api.tokens.refreshToken, isNull);
  });
}
