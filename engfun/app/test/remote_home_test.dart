import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('remote home maps real identifiers and titles', () async {
    final repo = RemoteLearningRepository(ApiClient(
      baseUrl: 'https://example.test',
      tokens: SessionTokens()..accessToken = 'a',
      transport: (method, uri, headers, body) async {
        expect(uri.path, '/api/v1/home');
        expect(headers['Authorization'], 'Bearer a');
        return const ApiResponse(200,
          '{"recommendations":[{"id":"42","category_id":"3","title":"Real course","level":"B1"}]}');
      },
    ));
    final items = await repo.recommendations();
    expect(items.single.id, '42');
    expect(items.single.title, 'Real course');
    expect(items.single.translation, isEmpty);
  });

  test('malformed remote course is rejected', () async {
    final repo = RemoteLearningRepository(ApiClient(
      baseUrl: 'https://example.test',
      tokens: SessionTokens()..accessToken = 'a',
      transport: (_, __, ___, ____) async =>
        const ApiResponse(200, '{"recommendations":[{"id":42}]}'),
    ));
    await expectLater(repo.recommendations(), throwsA(isA<ApiException>()));
  });
}
