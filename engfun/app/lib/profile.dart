import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'grammar.dart';
import 'learning_history.dart';
import 'study_plan.dart';
import 'settings.dart';

class LocalProfile {
  const LocalProfile(this.name, this.level);
  final String name, level;
  static Future<LocalProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalProfile(prefs.getString('profile_name_v1') ?? '英语学习者', prefs.getString('profile_level_v1') ?? 'A2');
  }
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name_v1', name);
    await prefs.setString('profile_level_v1', level);
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<LocalProfile> profile = LocalProfile.load();

  Future<void> edit(LocalProfile current) async {
    final controller = TextEditingController(text: current.name);
    var level = current.level;
    final updated = await showDialog<LocalProfile>(context: context, builder: (context) => StatefulBuilder(builder: (context, update) => AlertDialog(
      title: const Text('编辑个人资料'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: controller, maxLength: 30, decoration: const InputDecoration(labelText: '昵称')),
        DropdownButton<String>(value: level, items: ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) { if (v != null) { update(() => level = v); } }),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(onPressed: () {
          final name = controller.text.trim();
          if (name.isNotEmpty) { Navigator.pop(context, LocalProfile(name, level)); }
        }, child: const Text('保存')),
      ],
    )));
    controller.dispose();
    if (updated != null) {
      await updated.save();
      if (mounted) { setState(() => profile = Future.value(updated)); }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<LocalProfile>(
    future: profile,
    builder: (context, snapshot) {
      if (snapshot.hasError) { return Center(child: TextButton(onPressed: () => setState(() => profile = LocalProfile.load()), child: const Text('读取失败，重试'))); }
      if (!snapshot.hasData) { return const Center(child: CircularProgressIndicator()); }
      final current = snapshot.data!;
      return ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(20), child: Row(children: [
          const CircleAvatar(radius: 30, child: Icon(Icons.person_outline, size: 32)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(current.name, style: Theme.of(context).textTheme.titleLarge),
            Text('英语水平：${current.level}'),
            const Text('本地学习档案'),
          ])),
          IconButton(tooltip: '编辑个人资料', onPressed: () => edit(current), icon: const Icon(Icons.edit_outlined)),
        ]))),
        ListTile(leading: const Icon(Icons.track_changes), title: const Text('学习计划'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const StudyPlanPage()))),
        ListTile(leading: const Icon(Icons.history), title: const Text('学习记录'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const LearningHistoryPage()))),
        ListTile(leading: const Icon(Icons.bar_chart), title: const Text('语法学习统计'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GrammarStatsPage()))),
        ListTile(leading: const Icon(Icons.bookmarks_outlined), title: const Text('语法错题及收藏'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GrammarSavedPage()))),
        ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('设置'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SettingsPage()))),
        const ListTile(leading: Icon(Icons.info_outline), title: Text('关于 Engfun'), subtitle: Text('本地学习模式 · 暂未接入账户服务')),
      ]);
    },
  );
}
