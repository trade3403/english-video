import 'package:engfun/main.dart';
import 'package:engfun/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/reading.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('reading toggles translation', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReadingPage()));
    expect(find.text('人工智能如何改变生活'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('人工智能如何改变生活'), findsNothing);
  });
  testWidgets('home renders mock content and navigation', (tester) async {
    await tester.pumpWidget(EngfunApp(repository: MockLearningRepository()));
    await tester.pumpAndSettle();
    expect(find.text('Engfun'), findsOneWidget);
    expect(find.text('Good morning.'), findsOneWidget);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('我的 · 功能建设中'), findsOneWidget);
  });
}
