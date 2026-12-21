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
    if (!await prefs.setString('profile_name_v1', name)) { throw StateError('Unable to save profile name'); }
    if (!await prefs.setString('profile_level_v1', level)) { throw StateError('Unable to save profile level'); }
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
    final updated = await showDialog<LocalProfile>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ProfileEditDialog(current: current),
    );
    if (updated == null || !mounted) return;
    final nextProfile = Future<LocalProfile>.value(updated);
    setState(() { profile = nextProfile; });
  }

  Widget section(BuildContext context, String title, List<Widget> items) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
      Card(elevation: 0, color: Theme.of(context).colorScheme.surfaceContainerLow, margin: EdgeInsets.zero, child: Column(children: items)),
    ]),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<LocalProfile>(
    future: profile,
    builder: (context, snapshot) {
      if (snapshot.hasError) { return Center(child: TextButton(onPressed: () {
        final nextProfile = LocalProfile.load();
        setState(() { profile = nextProfile; });
      }, child: const Text('读取失败，重试'))); }
      if (!snapshot.hasData) { return const Center(child: CircularProgressIndicator()); }
      final current = snapshot.data!;
      final colors = Theme.of(context).colorScheme;
      return SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        Text('个人中心', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 26, backgroundColor: colors.primary, foregroundColor: colors.onPrimary, child: const Icon(Icons.person_outline, size: 28)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(current.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: colors.onPrimaryContainer)),
              const SizedBox(height: 4),
              Text('英语水平：${current.level}', style: TextStyle(color: colors.onPrimaryContainer)),
              Text('本地学习档案', style: TextStyle(color: colors.onPrimaryContainer)),
            ])),
          ]),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(onPressed: () => edit(current), icon: const Icon(Icons.edit_outlined), label: const Text('编辑个人资料')),
        ])),
        section(context, '我的学习', [
          ListTile(leading: const Icon(Icons.track_changes), title: const Text('学习计划'), subtitle: const Text('设置每日目标与任务'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const StudyPlanPage()))),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(leading: const Icon(Icons.history), title: const Text('学习记录'), subtitle: const Text('查看本地学习进度'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const LearningHistoryPage()))),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(leading: const Icon(Icons.bar_chart), title: const Text('语法学习统计'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GrammarStatsPage()))),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(leading: const Icon(Icons.bookmarks_outlined), title: const Text('语法错题及收藏'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GrammarSavedPage()))),
        ]),
        section(context, '应用与数据', [
          ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('设置'), subtitle: const Text('主题与设备数据'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SettingsPage()))),
          const Divider(height: 1, indent: 16, endIndent: 16),
          const ListTile(leading: Icon(Icons.info_outline), title: Text('关于 Engfun'), subtitle: Text('本地学习模式 · 暂未接入账户服务')),
        ]),
      ]));
    },
  );
}

class _ProfileEditDialog extends StatefulWidget {
  const _ProfileEditDialog({required this.current});
  final LocalProfile current;
  @override
  State<_ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<_ProfileEditDialog> {
  final form = GlobalKey<FormState>();
  late final controller = TextEditingController(text: widget.current.name);
  late String level = widget.current.level;
  bool saving = false;
  bool failed = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    final updated = LocalProfile(controller.text.trim(), level);
    setState(() { saving = true; failed = false; });
    try {
      await updated.save();
      if (mounted) Navigator.pop(context, updated);
    } catch (_) {
      if (mounted) setState(() { saving = false; failed = true; });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AlertDialog(
      scrollable: true,
      title: const Text('编辑个人资料'),
      content: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextFormField(controller: controller, enabled: !saving, maxLength: 30, decoration: const InputDecoration(labelText: '昵称'), validator: (v) => v == null || v.trim().isEmpty ? '请输入昵称' : null),
        const SizedBox(height: 12),
        const Text('英语水平'),
        DropdownButton<String>(
          isExpanded: true,
          value: ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].contains(level) ? level : null,
          hint: const Text('选择英语水平'),
          items: ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: saving ? null : (v) { if (v != null) setState(() => level = v); },
        ),
        const Text('资料仅保存在当前设备。'),
        if (failed) Text('保存失败，请重试', style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ])),
      actions: [
        TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(onPressed: saving ? null : save, child: Text(saving ? '保存中' : '保存')),
      ],
    ),
  );
}
