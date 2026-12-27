import 'dart:convert';
import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/review_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('due queue and idempotent submission preserve server version', () async {
    final payloads = <Object?>[];
    final service = ReviewService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (method, uri, headers, body) async {
        expect(headers['Authorization'], 'Bearer a');
        if (method == 'GET') {
          expect(uri.path, '/api/v1/reviews/due');
          expect(uri.queryParameters['cursor'], 'opaque');
          return const ApiResponse(200, '{"items":[{"word":{"id":"42","lemma":"learn","ipa":"l","part_of_speech":"verb","meaning":"学习","saved":true},"due_at":"2026-12-27T00:00:00Z","interval_days":1,"repetitions":2,"version":3}],"next_cursor":"next"}');
        }
        expect(uri.path, '/api/v1/reviews/submit');
        payloads.add(jsonDecode(body!));
        return const ApiResponse(200, '{"next_due":"2026-12-29T00:00:00Z","version":4}');
      },
    ));
    final page = await service.due(cursor: 'opaque');
    expect(page.nextCursor, 'next');
    final submission = ReviewSubmission(page.items.single, 2, requestId: 'test-1');
    expect((await service.submit(submission)).version, 4);
    await service.submit(submission);
    expect(payloads, [
      {'request_id':'test-1','word_id':'42','grade':2,'version':3},
      {'request_id':'test-1','word_id':'42','grade':2,'version':3},
    ]);
    expect(() => ReviewSubmission(page.items.single, 4), throwsArgumentError);
  });

  test('malformed due queue is rejected', () async {
    final service = ReviewService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (_, __, ___, ____) async =>
          const ApiResponse(200, '{"items":[{}],"next_cursor":""}'),
    ));
    await expectLater(service.due(), throwsA(isA<ApiException>()));
  });
}
