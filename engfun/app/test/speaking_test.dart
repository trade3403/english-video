import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/speaking.dart';
import 'package:engfun/speaking_service.dart';

class FakeSpeakingService implements SpeakingService {
  @override
  Future<String> reply(List<Map<String, String>> history, String message) async {
    if (message.toLowerCase().contains('coffee')) return 'How would you like your coffee?';
    return 'Tell me more about yourself.';
  }
}

void main() {
  testWidgets('speaking page sends text and shows reply', (tester) async {
    await tester.pumpWidget(MaterialApp(home: SpeakingPage(service: FakeSpeakingService())));
    await tester.enterText(find.byType(TextField), 'Hello, my name is Alex');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.text('Hello, my name is Alex'), findsOneWidget);
    expect(find.textContaining('Tell me more about yourself'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Order a coffee');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.textContaining('How would you like your coffee?'), findsOneWidget);
    expect(find.byTooltip('语音输入'), findsOneWidget);
  });
}
