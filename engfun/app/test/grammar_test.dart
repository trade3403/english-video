import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/grammar.dart';

void main() {
  test('grammar catalog filters by level and bilingual query', () {
    expect(filterGrammarLessons(level: 'A2').length, 3);
    expect(filterGrammarLessons(query: '被动语态').single.title, 'Passive Voice');
    expect(filterGrammarLessons(level: 'B2', query: 'present'), isEmpty);
  });
  testWidgets('grammar topic opens explanation and examples', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GrammarPage()));
    expect(find.text('Present Simple'), findsOneWidget);
    await tester.tap(find.text('Present Simple'));
    await tester.pumpAndSettle();
    expect(find.textContaining('habits, routines and facts'), findsOneWidget);
    expect(find.text('I study English every day.'), findsOneWidget);
  });
}
