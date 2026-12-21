import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/reading.dart';
import 'package:engfun/grammar.dart';

void main() {
  for (final brightness in Brightness.values) {
    Future<void> mount(WidgetTester tester, Widget page) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)), child: child!),
        home: page,
      ));
      await tester.pumpAndSettle();
    }
    testWidgets('reading controls fit narrow screen ${brightness.name}', (tester) async {
      await mount(tester, const ReadingPage());
      final toggle = find.byType(SwitchListTile);
      await tester.ensureVisible(toggle);
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      expect(find.text('人工智能如何改变生活'), findsNothing);
      final slider = find.byType(Slider);
      await tester.ensureVisible(slider);
      await tester.drag(slider, const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(slider).value, greaterThan(18));
      await tester.scrollUntilVisible(find.text('重点词汇'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('重点词汇'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets('grammar wrong answer and next question fit narrow screen ${brightness.name}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      // Do not carry a Future bound to the preceding widget test's fake clock.
      GrammarStats.pending = Future<void>.value();
      await mount(tester, GrammarPracticePage(lesson: grammarLessons.first));
      final answer = find.text('go');
      await tester.ensureVisible(answer);
      await tester.tap(answer);
      await tester.pumpAndSettle();
      await tester.tap(find.text('提交答案'));
      await tester.pumpAndSettle();
      final feedback = find.textContaining('回答错误');
      await tester.ensureVisible(feedback);
      expect(feedback, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('下一题'));
      await tester.pumpAndSettle();
      expect(find.text('They ___ English on Mondays.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        await GrammarStats.pending;
        final stats = await GrammarStats.load();
        expect(stats.total, 1);
        expect(stats.correct, 0);
        expect(await GrammarSavedStore.read(GrammarSavedStore.wrongKey), contains('She ___ to school every day.'));
      });
    });
  }
}
