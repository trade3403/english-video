import 'dart:async';
import 'dart:io';

import 'package:engfun/data/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late SessionTokens tokens;
  setUp(() => tokens = SessionTokens()..accessToken = 'test-token');

  ApiClient client(ApiTransport transport) => ApiClient(
    baseUrl: 'https://example.test',
    tokens: tokens,
    transport: transport,
    timeout: const Duration(milliseconds: 30),
  );

  test('encodes query and sends bearer and JSON', () async {
    final api = client((method, uri, headers, body) async {
      expect(method, 'POST');
      expect(uri.path, '/api/v1/words');
      expect(uri.queryParameters['q'], 'a & b');
      expect(headers['Authorization'], 'Bearer test-token');
      expect(headers['Content-Type'], 'application/json');
      expect(body, '{"grade":2}');
      return const ApiResponse(200, '{"ok":true}');
    });
    expect(await api.request('POST', ['words'],
        query: {'q': 'a & b'}, body: {'grade': 2}), {'ok': true});
  });

  test('public request omits credentials', () async {
    final api = client((method, uri, headers, body) async {
      expect(headers.containsKey('Authorization'), isFalse);
      return const ApiResponse(204, '');
    });
    expect(await api.request('POST', ['auth', 'login'],
        authenticated: false), isNull);
  });

  test('missing token blocks transport', () async {
    tokens.clear();
    final api = client((_, __, ___, ____) async {
      fail('Transport must not be called');
    });
    await expectLater(api.request('GET', ['home']),
        throwsA(isA<ApiException>().having(
            (e) => e.code, 'code', 'authentication_required')));
  });

  test('HTTP error and unauthorized are typed', () async {
    for (final status in [401, 500, 302]) {
      final api = client((_, __, ___, ____) async =>
          ApiResponse(status, 'not JSON'));
      await expectLater(api.request('GET', ['home']),
          throwsA(isA<ApiException>().having(
              (e) => e.status, 'status', status).having(
              (e) => e.code, 'code',
              status == 401 ? 'unauthorized' : 'http_error')));
    }
  });

  test('malformed response and network failure', () async {
    final invalid = client((_, __, ___, ____) async =>
        const ApiResponse(200, 'not JSON'));
    await expectLater(invalid.request('GET', ['home']),
        throwsA(isA<ApiException>().having(
            (e) => e.code, 'code', 'invalid_response')));
    final offline = client((_, __, ___, ____) async =>
        throw const SocketException('offline'));
    await expectLater(offline.request('GET', ['home']),
        throwsA(isA<ApiException>().having(
            (e) => e.code, 'code', 'network_error')));
  });

  test('timeout is typed', () async {
    final api = client((_, __, ___, ____) =>
        Completer<ApiResponse>().future);
    await expectLater(api.request('GET', ['home']),
        throwsA(isA<ApiException>().having(
            (e) => e.code, 'code', 'timeout')));
  });

  test('rejects unsafe origin and path', () async {
    expect(() => ApiClient(baseUrl: 'http://example.test', tokens: tokens),
        throwsArgumentError);
    final api = client((_, __, ___, ____) async {
      fail('Transport must not be called');
    });
    await expectLater(api.request('GET', ['..']), throwsArgumentError);
    await expectLater(api.request('GET', ['a/b']), throwsArgumentError);
  });
}
