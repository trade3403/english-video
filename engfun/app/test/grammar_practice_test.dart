import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/grammar.dart';

void main() {
  test('grammar questions have valid answers and explanations', () {
    expect(grammarQuestionBank.length, 6);
    for (final questions in grammarQuestionBank.values) {
      for (final q in questions) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    }
  });
  testWidgets('grammar practice submits answer and advances', (tester) async {
    await tester.pumpWidget(MaterialApp(home: GrammarPracticePage(lesson: grammarLessons.first)));
    expect(find.text('She ___ to school every day.'), findsOneWidget);
    final answer = find.text('goes');
    await tester.ensureVisible(answer);
    await tester.tap(answer);
    await tester.pump();
    final submit = find.text('提交答案');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.textContaining('回答正确'), findsOneWidget);
    await tester.tap(find.text('下一题'));
    await tester.pumpAndSettle();
    expect(find.text('They ___ English on Mondays.'), findsOneWidget);
  });
}
