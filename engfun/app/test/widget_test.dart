import 'package:engfun/main.dart';
import 'package:engfun/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/reading.dart';
import 'package:engfun/video.dart';
import 'package:flutter/material.dart';

void main() {
  test('subtitle cues contain bilingual text and ordered timestamps', () {
    expect(demoSubtitles, isNotEmpty);
    for (var i = 0; i < demoSubtitles.length; i++) {
      expect(demoSubtitles[i].english, isNotEmpty);
      expect(demoSubtitles[i].chinese, isNotEmpty);
      expect(demoSubtitles[i].end, greaterThan(demoSubtitles[i].start));
      if (i > 0) expect(demoSubtitles[i].start, greaterThanOrEqualTo(demoSubtitles[i - 1].end));
    }
  });
  testWidgets('video filters and opens lesson', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: VideoPage()));
    expect(find.text('Life Beyond Earth'), findsOneWidget);
    await tester.tap(find.text('生活'));
    await tester.pumpAndSettle();
    expect(find.text('Life Beyond Earth'), findsNothing);
    await tester.tap(find.text('A Morning in London'));
    await tester.pumpAndSettle();
    expect(find.text('加载测试视频'), findsOneWidget);
  });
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
