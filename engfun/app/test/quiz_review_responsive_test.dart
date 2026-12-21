import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/vocabulary_quiz.dart';
import 'package:engfun/vocabulary_review.dart';
import 'package:engfun/listening.dart';
import 'package:engfun/listening_quiz.dart';
import 'package:engfun/video_study.dart';

void main() {
  for (final brightness in Brightness.values) {
    Future<void> mount(WidgetTester tester, Widget page) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(MaterialApp(theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)), child: child!),
        home: page));
      await tester.pumpAndSettle();
    }
    Future<void> tapText(WidgetTester tester, String label) async {
      final finder = find.text(label);
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    testWidgets('word quiz wrong answer and advance ${brightness.name}', (tester) async {
      final store = VideoStudyStore();
      await mount(tester, VocabularyQuizPage(store: store));
      await tapText(tester, '欢迎');
      await tapText(tester, '提交答案');
      final feedback = find.textContaining('回答错误');
      await tester.ensureVisible(feedback);
      expect(feedback, findsOneWidget);
      expect(store.quizAttempts, 1);
      expect(store.quizCorrect, 0);
      expect(store.reviews['learn'], isNotNull);
      await tapText(tester, '下一题');
      expect(find.text('welcome'), findsOneWidget);
    });
    testWidgets('review reveal then grade and empty ${brightness.name}', (tester) async {
      final store = VideoStudyStore()..toggle('learn');
      await mount(tester, VocabularyReviewPage(store: store));
      expect(find.text('学习'), findsNothing);
      await tapText(tester, '显示释义');
      expect(find.text('学习'), findsOneWidget);
      await tapText(tester, '忘记了 · 10分钟后');
      expect(store.dueWords(), isEmpty);
      expect(find.text('今天没有到期单词'), findsOneWidget);
      expect(store.reviews['learn']!.dueAt.isAfter(DateTime.now()), isTrue);
    });
    testWidgets('listening quiz explanation and advance ${brightness.name}', (tester) async {
      const lesson = ListeningLesson(title: 'At the Coffee Shop', translation: '在咖啡店', category: '日常生活', level: 'A2', duration: '03:20', description: 'Demo');
      await mount(tester, const ListeningQuizPage(lesson: lesson));
      await tapText(tester, 'A glass of water');
      await tapText(tester, '提交答案');
      final feedback = find.textContaining('回答错误');
      await tester.ensureVisible(feedback);
      expect(feedback, findsOneWidget);
      await tapText(tester, '下一题');
      expect(find.text('How would the customer like the coffee?'), findsOneWidget);
    });
  }
}
