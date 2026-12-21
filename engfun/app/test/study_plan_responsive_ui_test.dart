import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/study_plan.dart';

void main() {
  for (final brightness in Brightness.values) {
    Future<void> mount(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)), child: child!),
        home: const StudyPlanPage(),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('study plan goal slider persists without losing the draft ${brightness.name}', (tester) async {
      await mount(tester);
      expect(find.text('20 分钟'), findsOneWidget);
      final slider = find.byType(Slider);
      await tester.ensureVisible(slider);
      await tester.tapAt(tester.getCenter(slider));
      await tester.pumpAndSettle();
      final goal = tester.widget<Slider>(slider).value.round();
      expect(goal, greaterThan(20));
      expect(find.text('$goal 分钟'), findsOneWidget);
      expect(find.text('计划目标，不代表实际学习时长。'), findsOneWidget);
      await tester.runAsync(() async {
        expect((await StudyPlan.load()).minutes, goal);
      });
      expect(tester.takeException(), isNull);
    });

    testWidgets('study plan tasks toggle and persist on narrow screen ${brightness.name}', (tester) async {
      await mount(tester);
      final task = find.widgetWithText(CheckboxListTile, '每日时文');
      await tester.scrollUntilVisible(task, 120);
      await tester.tap(task);
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(task).value, isTrue);
      expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, closeTo(1 / 6, 0.001));
      await tester.runAsync(() async {
        expect((await StudyPlan.load()).completed, {'每日时文'});
      });
      await tester.tap(task);
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(task).value, isFalse);
      await tester.runAsync(() async {
        expect((await StudyPlan.load()).completed, isEmpty);
      });
      await tester.scrollUntilVisible(find.text('语法课堂'), 120);
      expect(find.text('语法课堂'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
