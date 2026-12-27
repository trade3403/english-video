import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/vocabulary_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const word = '{"id":"42","lemma":"learn","ipa":"l","part_of_speech":"verb","meaning":"学习","saved":true}';
  test('search, detail, favorites and save use real API contract', () async {
    final calls = <String>[];
    final service = VocabularyService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (method, uri, headers, body) async {
        expect(headers['Authorization'], 'Bearer a');
        calls.add('$method ${uri.path}');
        if (method != 'GET') return const ApiResponse(204, '');
        if (uri.path.endsWith('/words/42')) {
          return const ApiResponse(200, '{"word":$word,"examples":[{"en_text":"Learn daily","zh_text":"每天学习"}]}');
        }
        if (uri.path == '/api/v1/words') {
          expect(uri.queryParameters['q'], 'learn');
          expect(uri.queryParameters['cursor'], 'opaque');
        }
        return const ApiResponse(200, '{"items":[$word],"next_cursor":"next"}');
      },
    ));
    final page = await service.search(' learn ', cursor: 'opaque');
    expect(page.items.single.lemma, 'learn');
    expect(page.nextCursor, 'next');
    expect((await service.detail('42')).examples.single.chinese, '每天学习');
    expect((await service.favorites()).items.single.saved, isTrue);
    await service.setSaved('42', true);
    await service.setSaved('42', false);
    expect(calls, [
      'GET /api/v1/words', 'GET /api/v1/words/42', 'GET /api/v1/me/words',
      'PUT /api/v1/me/words/42', 'DELETE /api/v1/me/words/42',
    ]);
  });

  test('rejects malformed vocabulary payload', () async {
    final service = VocabularyService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (_, __, ___, ____) async =>
          const ApiResponse(200, '{"items":[{"id":42}],"next_cursor":""}'),
    ));
    await expectLater(service.search(''), throwsA(isA<ApiException>()));
  });
}
