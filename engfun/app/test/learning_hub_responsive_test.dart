import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/main.dart';
import 'package:engfun/data/repository.dart';
import 'package:engfun/reading.dart';
import 'package:engfun/video.dart';
import 'package:engfun/vocabulary.dart';
import 'package:engfun/listening.dart';
import 'package:engfun/speaking.dart';
import 'package:engfun/grammar.dart';
import 'package:engfun/study_plan.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('learning hub routes and scroll at 320dp ${brightness.name} scale $scale', (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 720);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness, useMaterial3: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Shell(repository: MockLearningRepository()),
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(NavigationDestination, '学习'));
        await tester.pumpAndSettle();
        expect(find.byType(NavigationDestination), findsNWidgets(5));
        expect(find.text('探索课程'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final routes = <String, Type>{
          '学习计划': StudyPlanPage,
          '视频精听': VideoPage,
          '每日时文': ReadingPage,
          'AI口语': SpeakingPage,
          '智能词汇': VocabularyPage,
          '语法课堂': GrammarPage,
          '听力训练': ListeningPage,
        };
        for (final entry in routes.entries) {
          final target = find.descendant(
            of: find.byType(ListView),
            matching: find.text(entry.key),
          );
          await tester.scrollUntilVisible(target, 160);
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(find.byType(entry.value), findsOneWidget);
          expect(tester.takeException(), isNull);
          tester.state<NavigatorState>(find.byType(Navigator)).pop();
          await tester.pumpAndSettle();
          expect(find.byType(NavigationDestination), findsNWidgets(5));
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
