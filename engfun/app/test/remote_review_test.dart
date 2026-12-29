import 'dart:async';
import 'dart:convert';

import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/review_service.dart';
import 'package:engfun/remote_review.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const queue = ApiResponse(200, '{"items":[{"word":{"id":"42","lemma":"learn","ipa":"l","part_of_speech":"verb","meaning":"学习","saved":true},"due_at":"2026-12-27T00:00:00Z","interval_days":1,"repetitions":2,"version":3}],"next_cursor":""}');
const empty = ApiResponse(200, '{"items":[],"next_cursor":""}');

void main() {
  test('submission rejects stale response versions', () async {
    final service = ReviewService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (method, uri, headers, body) async => method == 'GET'
          ? queue
          : const ApiResponse(200, '{"version":3,"next_due":"2026-12-29T00:00:00Z"}'),
    ));
    final card = (await service.due()).items.single;
    await expectLater(service.submit(ReviewSubmission(card, 1)),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'invalid_review')));
  });

  testWidgets('hide meaning, guard double taps and retry identical grade', (tester) async {
    final first = Completer<ApiResponse>();
    final bodies = <String>[];
    final service = ReviewService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (method, uri, headers, body) async {
        if (method == 'GET') return queue;
        bodies.add(body!);
        if (bodies.length == 1) return first.future;
        return const ApiResponse(200, '{"version":4,"next_due":"2026-12-29T00:00:00Z"}');
      },
    ));
    await tester.pumpWidget(MaterialApp(home: RemoteReviewPage(service: service)));
    await tester.pumpAndSettle();
    expect(find.textContaining('学习'), findsNothing);
    await tester.tap(find.text('显示答案'));
    await tester.pumpAndSettle();
    expect(find.textContaining('学习'), findsOneWidget);
    await tester.tap(find.text('良好'));
    await tester.tap(find.text('良好'));
    expect(jsonDecode(bodies.single)['grade'], 2);
    first.complete(const ApiResponse(503, ''));
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(bodies, [bodies.first, bodies.first]);
    expect(find.text('本轮复习完成'), findsOneWidget);
    final time = DateTime.utc(2026, 12, 29).toLocal().toString().split('.').first;
    expect(find.textContaining(time), findsOneWidget);
  });

  testWidgets('conflict refreshes queue on narrow dark screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var reads = 0;
    final service = ReviewService(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (method, uri, headers, body) async {
        if (method == 'GET') return ++reads == 1 ? queue : empty;
        return const ApiResponse(409, '{"status":"version_conflict"}');
      },
    ));
    await tester.pumpWidget(MaterialApp(theme: ThemeData.dark(),
      home: MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: RemoteReviewPage(service: service))));
    await tester.pumpAndSettle();
    for (final label in ['显示答案', '轻松']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(reads, 2);
    expect(find.text('暂无到期单词'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
