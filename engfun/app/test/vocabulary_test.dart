import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/vocabulary.dart';

void main() {
  test('vocabulary search combines language and level', () {
    expect(searchVocabulary(' LEARN ', 'A2').single.word, 'learn');
    expect(searchVocabulary('探索', 'B1').single.word, 'explore');
    expect(searchVocabulary('learn', 'B2'), isEmpty);
  });
  testWidgets('search and open word detail', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: VocabularyPage())));
    await tester.enterText(find.byType(TextField), 'learn');
    await tester.pumpAndSettle();
    final result = find.widgetWithText(ListTile, 'learn');
    expect(result, findsOneWidget);
    await tester.tap(result);
    await tester.pumpAndSettle();
    expect(find.text('We learn something new every day.'), findsOneWidget);
  });
}
