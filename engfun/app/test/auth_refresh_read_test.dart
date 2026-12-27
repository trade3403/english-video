import 'dart:convert';

import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const profile = '{"id":"1","email":"a@example.test","nickname":"Learner","level":"A2","timezone":"UTC"}';

  test('concurrent profile reads rotate once and retry safely', () async {
    final tokens = SessionTokens()
      ..accessToken = 'old-a'
      ..refreshToken = 'old-r';
    var rotations = 0;
    var reads = 0;
    final auth = AuthService(ApiClient(
      baseUrl: 'https://example.test', tokens: tokens,
      transport: (method, uri, headers, body) async {
        if (uri.path.endsWith('/refresh')) {
          rotations++;
          expect(jsonDecode(body!)['refresh_token'], 'old-r');
          return const ApiResponse(200, '{"access_token":"new-a","refresh_token":"new-r"}');
        }
        reads++;
        if (headers['Authorization'] == 'Bearer old-a') {
          return const ApiResponse(401, '');
        }
        expect(headers['Authorization'], 'Bearer new-a');
        return const ApiResponse(200, profile);
      },
    ));
    final results = await Future.wait([auth.profile(), auth.profile()]);
    expect(results.map((p) => p.id), ['1', '1']);
    expect(rotations, 1);
    expect(reads, 3);
  });

  test('second unauthorized response does not loop', () async {
    final tokens = SessionTokens()
      ..accessToken = 'a'
      ..refreshToken = 'r';
    var rotations = 0;
    final auth = AuthService(ApiClient(
      baseUrl: 'https://example.test', tokens: tokens,
      transport: (method, uri, headers, body) async {
        if (uri.path.endsWith('/refresh')) {
          rotations++;
          return const ApiResponse(200, '{"access_token":"b","refresh_token":"s"}');
        }
        return const ApiResponse(401, '');
      },
    ));
    await expectLater(auth.profile(), throwsA(isA<ApiException>()));
    expect(rotations, 1);
  });

  test('failed rotation clears session and does not retry read', () async {
    final tokens = SessionTokens()
      ..accessToken = 'a'
      ..refreshToken = 'r';
    var reads = 0;
    final auth = AuthService(ApiClient(
      baseUrl: 'https://example.test', tokens: tokens,
      transport: (method, uri, headers, body) async {
        if (uri.path.endsWith('/refresh')) return const ApiResponse(503, '');
        reads++;
        return const ApiResponse(401, '');
      },
    ));
    await expectLater(auth.profile(), throwsA(isA<ApiException>()));
    expect(reads, 1);
    expect(tokens.accessToken, isNull);
    expect(tokens.refreshToken, isNull);
  });
}
