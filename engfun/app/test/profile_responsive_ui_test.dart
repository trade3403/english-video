import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/profile.dart';
import 'package:engfun/settings.dart';

void main() {
  for (final brightness in Brightness.values) {
    Future<void> mount(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      appSettings.theme.value = ThemeMode.system;
      addTearDown(() => appSettings.theme.value = ThemeMode.system);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)), child: child!),
        home: const Scaffold(body: ProfilePage()),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('profile edit validates and persists on narrow screen ${brightness.name}', (tester) async {
      await mount(tester);
      await tester.tap(find.text('编辑个人资料'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('请输入昵称'), findsOneWidget);
      final name = List.filled(30, '学').join();
      await tester.enterText(find.byType(TextFormField), name);
      final dropdown = find.byType(DropdownButton<String>);
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('B1').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(name), findsOneWidget);
      expect(find.text('英语水平：B1'), findsOneWidget);
      await tester.runAsync(() async {
        final saved = await LocalProfile.load();
        expect(saved.name, name);
        expect(saved.level, 'B1');
      });
      expect(tester.takeException(), isNull);
    });

    testWidgets('profile history and settings routes fit narrow screen ${brightness.name}', (tester) async {
      await mount(tester);
      await tester.scrollUntilVisible(find.text('学习记录'), 150);
      await tester.tap(find.text('学习记录'));
      await tester.pumpAndSettle();
      expect(find.text('累计学习概览'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('暂无视频学习记录'), 150);
      expect(find.text('暂无视频学习记录'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('设置'), 150);
      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();
      expect(find.text('外观'), findsOneWidget);
      await tester.tap(find.text('深色模式'));
      await tester.pumpAndSettle();
      expect(appSettings.theme.value, ThemeMode.dark);
      expect(tester.widget<RadioListTile<ThemeMode>>(find.widgetWithText(RadioListTile<ThemeMode>, '深色模式')).groupValue, ThemeMode.dark);
      await tester.scrollUntilVisible(find.text('数据存储'), 150);
      expect(find.text('数据存储'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
