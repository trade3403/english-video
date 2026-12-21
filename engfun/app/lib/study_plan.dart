import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StudyPlan {
  const StudyPlan(this.minutes, this.completed);
  final int minutes;
  final Set<String> completed;
  static const tasks = ['每日时文', '视频精听', '智能词汇', '听力训练', 'AI口语', '语法课堂'];
  static String dayKey(DateTime date) => '${date.year}-${date.month}-${date.day}';
  static Future<StudyPlan> load({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final minutes = prefs.getInt('plan_minutes_v1') ?? 20;
    final done = prefs.getStringList('plan_done_${dayKey(now ?? DateTime.now())}') ?? [];
    return StudyPlan(minutes.clamp(5, 120).toInt(), done.where(tasks.contains).toSet());
  }
  Future<void> save({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('plan_minutes_v1', minutes);
    await prefs.setStringList('plan_done_${dayKey(now ?? DateTime.now())}', completed.toList());
  }
}

class StudyPlanPage extends StatefulWidget {
  const StudyPlanPage({super.key});
  @override
  State<StudyPlanPage> createState() => _StudyPlanPageState();
}

class _StudyPlanPageState extends State<StudyPlanPage> {
  late Future<StudyPlan> plan = StudyPlan.load();
  bool saving = false;
  Future<void> update(StudyPlan next) async {
    if (saving) { return; }
    setState(() => saving = true);
    try {
      await next.save();
      if (mounted) { setState(() => plan = Future.value(next)); }
    } catch (_) {
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('保存失败，请重试'))); }
    } finally {
      if (mounted) { setState(() => saving = false); }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('学习计划')),
    body: FutureBuilder<StudyPlan>(future: plan, builder: (context, snapshot) {
      if (snapshot.hasError) { return Center(child: TextButton(onPressed: () => setState(() => plan = StudyPlan.load()), child: const Text('读取失败，重试'))); }
      if (!snapshot.hasData) { return const Center(child: CircularProgressIndicator()); }
      final current = snapshot.data!;
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text('每日学习目标', style: Theme.of(context).textTheme.headlineSmall),
        Text('${current.minutes} 分钟'),
        Slider(value: current.minutes.toDouble(), min: 5, max: 120, divisions: 23, label: '${current.minutes} 分钟', onChanged: saving ? null : (v) => setState(() => plan = Future.value(StudyPlan(v.round(), current.completed))), onChangeEnd: saving ? null : (v) => update(StudyPlan(v.round(), current.completed))),
        const Divider(),
        Text('今日任务 ${current.completed.length} / ${StudyPlan.tasks.length}'),
        LinearProgressIndicator(value: current.completed.length / StudyPlan.tasks.length),
        for (final task in StudyPlan.tasks) CheckboxListTile(title: Text(task), value: current.completed.contains(task), onChanged: saving ? null : (checked) {
          final next = {...current.completed};
          if (checked == true) { next.add(task); } else { next.remove(task); }
          update(StudyPlan(current.minutes, next));
        }),
        const Text('任务由你手动标记完成；目标分钟数不代表实际学习时长。'),
      ]);
    }),
  );
}
