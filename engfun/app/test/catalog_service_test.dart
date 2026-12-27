import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/catalog_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catalog categories, cursor and detail use server identifiers', () async {
    final service = CatalogService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (method, uri, headers, body) async {
        expect(headers['Authorization'], 'Bearer a');
        if (uri.path.endsWith('/categories')) {
          return const ApiResponse(200, '{"items":[{"id":"1","slug":"reading","name":"Reading"}]}');
        }
        if (uri.path.endsWith('/courses')) {
          expect(uri.queryParameters['category'], 'reading');
          expect(uri.queryParameters['cursor'], 'opaque');
          return const ApiResponse(200, '{"items":[{"id":"42","title":"Course","level":"B1"}],"next_cursor":"next"}');
        }
        expect(uri.path, '/api/v1/courses/42');
        return const ApiResponse(200, '{"course":{"id":"42","title":"Course","level":"B1"},"lessons":[{"id":"9","title":"Lesson","kind":"article"}]}');
      },
    ));
    expect((await service.categories()).single.slug, 'reading');
    final page = await service.courses(category: 'reading', cursor: 'opaque');
    expect(page.nextCursor, 'next');
    expect((await service.detail(page.items.single.id)).lessons.single.id, '9');
  });

  test('rejects malformed catalog response', () async {
    final service = CatalogService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (_, __, ___, ____) async => const ApiResponse(200, '{"items":[]}'),
    ));
    await expectLater(service.courses(), throwsA(isA<ApiException>()));
  });
}
