import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/vocabulary_service.dart';
import 'package:engfun/remote_vocabulary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('remote word detail and favorite toggle', (tester) async {
    var saved = false;
    String word() => '{"id":"42","lemma":"learn","ipa":"l","part_of_speech":"verb","meaning":"学习","saved":$saved}';
    final service = VocabularyService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (method, uri, headers, body) async {
        if (method == 'PUT') {
          saved = true;
          return const ApiResponse(204, '');
        }
        if (uri.path.endsWith('/words/42')) {
          return ApiResponse(200, '{"word":${word()},"examples":[{"en_text":"Learn daily","zh_text":"每天学习"}]}');
        }
        return ApiResponse(200, '{"items":[${word()}],"next_cursor":""}');
      },
    ));
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: RemoteVocabularyPage(service: service))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('learn'));
    await tester.pumpAndSettle();
    expect(find.text('Learn daily'), findsOneWidget);
    await tester.tap(find.text('添加收藏'));
    await tester.pumpAndSettle();
    expect(saved, isTrue);
    expect(find.text('取消收藏'), findsOneWidget);
  });
}
