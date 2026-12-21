import 'package:engfun/main.dart';
import 'package:engfun/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/reading.dart';
import 'package:engfun/video.dart';
import 'package:engfun/subtitles.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('subtitle timeline boundaries', () {
    expect(activeCueIndex(demoSubtitles, Duration.zero), 0);
    expect(activeCueIndex(demoSubtitles, const Duration(seconds: 4)), 1);
    expect(activeCueIndex(demoSubtitles, const Duration(seconds: 12)), -1);
  });
  testWidgets('subtitle modes and seek', (tester) async {
    Duration? seek;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SubtitlePanel(cues: demoSubtitles, position: const Duration(seconds: 4), mode: SubtitleMode.english, onSeek: (v) => seek = v))));
    expect(find.text(demoSubtitles.first.chinese), findsNothing);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile, demoSubtitles[1].english)).selected, isTrue);
    await tester.tap(find.text(demoSubtitles.first.english));
    expect(seek, Duration.zero);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SubtitlePanel(cues: demoSubtitles, position: Duration.zero, mode: SubtitleMode.hidden))));
    expect(find.byType(ListTile), findsNothing);
  });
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
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(EngfunApp(repository: MockLearningRepository()));
    await tester.pumpAndSettle();
    expect(find.text('Engfun'), findsOneWidget);
    expect(find.text('Good morning.'), findsOneWidget);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('英语学习者'), findsOneWidget);
    expect(find.text('本地学习档案'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });
}
