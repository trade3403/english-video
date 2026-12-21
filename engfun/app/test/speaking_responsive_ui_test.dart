import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/speaking.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('speaking feedback and reset fit narrow screen ${brightness.name}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)), child: child!),
        home: const SpeakingPage(),
      ));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'I would like a coffee, please.');
      await tester.tap(find.byTooltip('发送消息'));
      await tester.pumpAndSettle();
      final feedback = find.text('口语表达反馈');
      await tester.ensureVisible(feedback);
      await tester.tap(feedback);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('本地文本启发式评估，不代表真实发音准确率。'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('清空对话'));
      await tester.pumpAndSettle();
      expect(find.text('口语表达反馈'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
