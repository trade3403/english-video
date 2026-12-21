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
        for (final option in ThemeMode.values)
          ListTile(
            title: Text(names[option]!),
            leading: Icon(option == mode ? Icons.radio_button_checked : Icons.radio_button_unchecked),
            onTap: () async {
              try { await appSettings.setTheme(option); }
              catch (_) {
                if (context.mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('保存失败，请重试'))); }
              }
            },
          ),
        const Divider(),
        Text('关于应用', style: Theme.of(context).textTheme.titleLarge),
        const ListTile(title: Text('Engfun'), subtitle: Text('版本 0.1.0 · 本地学习模式')),
        const ListTile(title: Text('数据存储'), subtitle: Text('个人资料及学习记录保存在当前设备，暂未接入账户同步。')),
      ]),
    ),
  );
}
