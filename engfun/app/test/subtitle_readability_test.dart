import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/subtitles.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('subtitle contractions and word lookup fit narrow screen ${brightness.name}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? selected;
      Future<void> mount(SubtitleMode mode) async {
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)), child: child!),
          home: Scaffold(body: ListView(children: [
            SubtitlePanel(cues: demoSubtitles, position: Duration.zero, mode: mode, onWord: (word) => selected = word),
          ])),
        ));
        await tester.pumpAndSettle();
      }
      await mount(SubtitleMode.bilingual);
      expect(find.text("today's"), findsOneWidget);
      expect(find.text("Let's"), findsOneWidget);
      await tester.tap(find.text('welcome'));
      await tester.pumpAndSettle();
      expect(selected, 'welcome');
      expect(find.text(demoSubtitles.first.chinese), findsOneWidget);
      expect(tester.takeException(), isNull);
      await mount(SubtitleMode.english);
      expect(find.text(demoSubtitles.first.chinese), findsNothing);
      expect(find.text("today's"), findsOneWidget);
      await mount(SubtitleMode.hidden);
      expect(find.text("today's"), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
