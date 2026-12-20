import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/listening.dart';

void main() {
  test('listening filters by category, level and bilingual query', () {
    expect(filterListeningLessons(category: '自然科学').length, 2);
    expect(filterListeningLessons(level: 'A2').single.title, 'At the Coffee Shop');
    expect(filterListeningLessons(query: '博物馆').single.title, 'A Trip to the Museum');
    expect(filterListeningLessons(category: '职场英语', level: 'B2'), isEmpty);
  });
  testWidgets('listening course opens detail', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ListeningPage()));
    expect(find.text('At the Coffee Shop'), findsOneWidget);
    await tester.tap(find.text('At the Coffee Shop'));
    await tester.pumpAndSettle();
    expect(find.text('音频播放器将在 F06.2 接入。'), findsOneWidget);
  });
}
