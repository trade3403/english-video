import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/listening.dart';
import 'package:engfun/listening_quiz.dart';

void main() {
  test('listening quiz bank has valid options and answer indexes', () {
    expect(listeningQuestionBank, isNotEmpty);
    for (final questions in listeningQuestionBank.values) {
      for (final q in questions) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    }
  });
  testWidgets('listening quiz checks answer and shows result', (tester) async {
    const lesson = ListeningLesson(title: 'At the Coffee Shop', translation: '在咖啡店', category: '日常生活', level: 'A2', duration: '03:20', description: 'Demo');
    await tester.pumpWidget(const MaterialApp(home: ListeningQuizPage(lesson: lesson)));
    expect(find.text('What would the customer like?'), findsOneWidget);
    final answer = find.text('A cup of coffee');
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
    expect(find.text('How would the customer like the coffee?'), findsOneWidget);
  });
}
