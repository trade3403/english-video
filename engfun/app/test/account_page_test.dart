import 'package:engfun/account_page.dart';
import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('login loads remote profile and logout clears session', (tester) async {
    final tokens = SessionTokens();
    final auth = AuthService(ApiClient(baseUrl: 'https://example.test',
        tokens: tokens, transport: (method, uri, headers, body) async {
      if (uri.path.endsWith('/login')) {
        return const ApiResponse(200, '{"access_token":"a","refresh_token":"r"}');
      }
      if (uri.path.endsWith('/logout')) return const ApiResponse(204, '');
      return const ApiResponse(200, '{"id":"1","email":"a@example.test","nickname":"Learner","level":"A2","timezone":"UTC"}');
    }));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: AccountPage(auth: auth))));
    await tester.enterText(find.byType(TextField).at(0), 'a@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'password1234');
    await tester.tap(find.text('登录'));
    await tester.pumpAndSettle();
    expect(find.text('a@example.test'), findsOneWidget);
    await tester.ensureVisible(find.text('退出登录'));
    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();
    expect(tokens.accessToken, isNull);
    expect(find.text('登录'), findsOneWidget);
  });
}
