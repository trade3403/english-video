import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/video.dart';
import 'package:engfun/listening.dart';

void main() {
  for (final brightness in Brightness.values) {
    Future<void> mount(WidgetTester tester, Widget page) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)), child: child!),
        home: page,
      ));
      await tester.pumpAndSettle();
    }
    testWidgets('video filters and detail fit narrow screen ${brightness.name}', (tester) async {
      await mount(tester, const VideoPage());
      await tester.tap(find.widgetWithText(ChoiceChip, '科技'));
      await tester.pumpAndSettle();
      expect(find.text('找到 1 节课程'), findsOneWidget);
      final title = find.text('Life Beyond Earth');
      await tester.ensureVisible(title);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.text('视频课程'), findsOneWidget);
      expect(find.text('加载测试视频'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('找到 1 节课程'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets('listening search and detail fit narrow screen ${brightness.name}', (tester) async {
      await mount(tester, const ListeningPage());
      await tester.enterText(find.byType(TextField), 'coffee');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('找到 1 节课程'), findsOneWidget);
      final title = find.text('At the Coffee Shop');
      await tester.ensureVisible(title);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.text('听力课程详情'), findsOneWidget);
      await tester.ensureVisible(find.text('加载测试音频'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('找到 1 节课程'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
