import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/settings.dart';

void main() {
  test('theme preference restores and persists', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings();
    await settings.restore();
    expect(settings.theme.value, ThemeMode.system);
    await settings.setTheme(ThemeMode.dark);
    final restored = AppSettings();
    await restored.restore();
    expect(restored.theme.value, ThemeMode.dark);
    settings.theme.dispose();
    restored.theme.dispose();
  });
}
