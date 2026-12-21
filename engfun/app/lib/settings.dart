import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  final theme = ValueNotifier<ThemeMode>(ThemeMode.system);
  static const key = 'engfun.theme.v1';

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(key);
    theme.value = ThemeMode.values.firstWhere((mode) => mode.name == saved, orElse: () => ThemeMode.system);
  }

  Future<void> setTheme(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(key, mode.name)) { throw StateError('Unable to save theme'); }
    theme.value = mode;
  }
}

final appSettings = AppSettings();

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  static const names = {ThemeMode.system: '跟随系统', ThemeMode.light: '浅色模式', ThemeMode.dark: '深色模式'};

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('设置')),
    body: ValueListenableBuilder<ThemeMode>(
      valueListenable: appSettings.theme,
      builder: (context, mode, child) => ListView(padding: const EdgeInsets.all(16), children: [
        Text('外观', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(elevation: 0, color: Theme.of(context).colorScheme.surfaceContainerLow, child: Column(children: [
          for (final option in ThemeMode.values)
            RadioListTile<ThemeMode>(
              title: Text(names[option]!),
              secondary: Icon(switch (option) { ThemeMode.system => Icons.brightness_auto_outlined, ThemeMode.light => Icons.light_mode_outlined, ThemeMode.dark => Icons.dark_mode_outlined }),
              value: option,
              groupValue: mode,
              onChanged: (value) async {
                if (value == null) return;
                try { await appSettings.setTheme(value); }
                catch (_) {
                  if (context.mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('保存失败，请重试'))); }
                }
              },
            ),
        ])),
        const SizedBox(height: 24),
        Text('关于应用', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(elevation: 0, color: Theme.of(context).colorScheme.surfaceContainerLow, child: const Column(children: [
          ListTile(leading: Icon(Icons.info_outline), title: Text('Engfun'), subtitle: Text('版本 0.1.0 · 本地学习模式')),
          Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(leading: Icon(Icons.storage_outlined), title: Text('数据存储'), subtitle: Text('个人资料及学习记录保存在当前设备，暂未接入账户同步。')),
        ])),
      ]),
    ),
  );
}
