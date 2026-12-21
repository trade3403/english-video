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
    if (!await prefs.setInt('plan_minutes_v1', minutes)) { throw StateError('Unable to save goal'); }
    if (!await prefs.setStringList('plan_done_${dayKey(now ?? DateTime.now())}', completed.toList())) { throw StateError('Unable to save tasks'); }
  }
}

class StudyPlanPage extends StatefulWidget {
  const StudyPlanPage({super.key});
  @override
  State<StudyPlanPage> createState() => _StudyPlanPageState();
}

class _StudyPlanPageState extends State<StudyPlanPage> {
  late Future<StudyPlan> plan = StudyPlan.load();
  double? draftMinutes;
  bool saving = false;

  Future<void> update(StudyPlan next) async {
    if (saving) return;
    setState(() { saving = true; });
    try {
      await next.save();
      if (!mounted) return;
      final updated = Future<StudyPlan>.value(next);
      setState(() { plan = updated; draftMinutes = null; });
    } catch (_) {
      if (!mounted) return;
      final reloaded = StudyPlan.load();
      setState(() { plan = reloaded; draftMinutes = null; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('保存失败，请重试')));
    } finally {
      if (mounted) setState(() { saving = false; });
    }
  }

  static const taskIcons = [Icons.article_outlined, Icons.play_circle_outline, Icons.menu_book_outlined, Icons.headphones, Icons.mic_none, Icons.school_outlined];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('学习计划')),
    body: FutureBuilder<StudyPlan>(future: plan, builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: TextButton(onPressed: () {
          final reloaded = StudyPlan.load();
          setState(() { plan = reloaded; draftMinutes = null; });
        }, child: const Text('读取失败，重试')));
      }
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final current = snapshot.data!;
      final goal = draftMinutes ?? current.minutes.toDouble();
      final done = current.completed.length;
      final total = StudyPlan.tasks.length;
      final colors = Theme.of(context).colorScheme;
      final typography = Theme.of(context).textTheme;
      return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.track_changes, color: colors.onPrimaryContainer),
              const SizedBox(width: 8),
              Expanded(child: Text('每日学习目标', style: typography.titleMedium?.copyWith(color: colors.onPrimaryContainer, fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 12),
            Text('${goal.round()} 分钟', style: typography.headlineMedium?.copyWith(color: colors.onPrimaryContainer, fontWeight: FontWeight.w800)),
            Text('计划目标，不代表实际学习时长。', style: TextStyle(color: colors.onPrimaryContainer)),
            Slider(value: goal, min: 5, max: 120, divisions: 23, label: '${goal.round()} 分钟',
              onChanged: saving ? null : (v) => setState(() { draftMinutes = v; }),
              onChangeEnd: saving ? null : (v) => update(StudyPlan(v.round(), current.completed))),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('5 分钟', style: TextStyle(color: colors.onPrimaryContainer)),
              Text('120 分钟', style: TextStyle(color: colors.onPrimaryContainer)),
            ]),
          ]),
        ),
        const SizedBox(height: 20),
        Text('今日任务 $done / $total', style: typography.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Card(elevation: 0, color: colors.surfaceContainerLow, margin: EdgeInsets.zero, child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(done == total ? '今日任务全部完成' : '还有 ${total - done} 项待完成', style: typography.titleMedium),
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: done / total, minHeight: 8, semanticsLabel: '手动任务完成进度')),
            const SizedBox(height: 8),
            Text('任务由你手动标记完成', style: TextStyle(color: colors.onSurfaceVariant)),
          ]),
        )),
        const SizedBox(height: 12),
        Card(elevation: 0, color: colors.surfaceContainerLow, margin: EdgeInsets.zero, child: Column(children: [
          for (var i = 0; i < total; i++) ...[
            CheckboxListTile(
              secondary: Icon(taskIcons[i], color: colors.onSurfaceVariant),
              title: Text(StudyPlan.tasks[i]),
              value: current.completed.contains(StudyPlan.tasks[i]),
              onChanged: saving ? null : (checked) {
                final task = StudyPlan.tasks[i];
                final next = {...current.completed};
                if (checked == true) { next.add(task); } else { next.remove(task); }
                update(StudyPlan(current.minutes, next));
              }),
            if (i < total - 1) const Divider(height: 1, indent: 16, endIndent: 16),
          ],
        ])),
        const SizedBox(height: 12),
        Text(saving ? '正在保存…' : '学习计划保存在本机，每天重新开始任务清单。', style: TextStyle(color: colors.onSurfaceVariant)),
      ]);
    }),
  );
}
