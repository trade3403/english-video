import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/learning_history.dart';
import 'package:engfun/video_study.dart';

void main() {
  testWidgets('learning history shows recorded video progress', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = VideoStudyStore();
    store.record('Example lesson', const Duration(seconds: 42));
    await tester.pumpWidget(MaterialApp(home: LearningHistoryPage(store: store)));
    await tester.pumpAndSettle();
    expect(find.text('学习记录'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Example lesson'), 150);
    expect(find.text('上次位置：42 秒'), findsOneWidget);
  });
}
