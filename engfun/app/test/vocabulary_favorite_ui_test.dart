import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/vocabulary.dart';
import 'package:engfun/video_study.dart';

void main() {
  testWidgets('word detail toggles shared favorites', (tester) async {
    videoStudy.favorites.remove('learn');
    addTearDown(() => videoStudy.favorites.remove('learn'));
    await tester.pumpWidget(MaterialApp(home: VocabularyDetail(entry: vocabularyEntries.first)));
    await tester.tap(find.text('收藏单词'));
    await tester.pumpAndSettle();
    expect(videoStudy.favorites.contains('learn'), isTrue);
    expect(find.text('取消收藏'), findsOneWidget);
    await tester.tap(find.text('取消收藏'));
    await tester.pumpAndSettle();
    expect(videoStudy.favorites.contains('learn'), isFalse);
  });
}
