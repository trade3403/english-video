import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'media_course_ui.dart';

class GrammarLesson {
  const GrammarLesson({required this.title, required this.translation, required this.level, required this.summary, required this.examples});
  final String title, translation, level, summary;
  final List<String> examples;
}

const grammarLessons = [
  GrammarLesson(title: 'Present Simple', translation: '一般现在时', level: 'A2', summary: 'Use the present simple for habits, routines and facts.', examples: ['I study English every day.', 'She works in a library.', 'Water boils at 100°C.']),
  GrammarLesson(title: 'Present Continuous', translation: '现在进行时', level: 'A2', summary: 'Use am/is/are + verb-ing for actions happening now.', examples: ['I am reading now.', 'They are having lunch.', 'She is learning English.']),
  GrammarLesson(title: 'Past Simple', translation: '一般过去时', level: 'A2', summary: 'Use the past simple for completed actions in the past.', examples: ['I visited London last year.', 'He watched a film yesterday.', 'We went home early.']),
  GrammarLesson(title: 'Present Perfect', translation: '现在完成时', level: 'B1', summary: 'Use have/has + past participle for experience or present relevance.', examples: ['I have finished my homework.', 'She has visited Japan.', 'We have known each other for years.']),
  GrammarLesson(title: 'First Conditional', translation: '第一条件句', level: 'B1', summary: 'Use if + present simple, will + base verb for real future possibilities.', examples: ['If it rains, I will stay home.', 'If you study, you will improve.', 'We will call you if we need help.']),
  GrammarLesson(title: 'Passive Voice', translation: '被动语态', level: 'B2', summary: 'Use be + past participle when the action or receiver is important.', examples: ['The book was written in 1920.', 'English is spoken worldwide.', 'The room is cleaned every day.']),
];

List<GrammarLesson> filterGrammarLessons({String level = '全部', String query = ''}) {
  final q = query.trim().toLowerCase();
  return grammarLessons.where((lesson) => (level == '全部' || lesson.level == level) && (q.isEmpty || lesson.title.toLowerCase().contains(q) || lesson.translation.contains(q))).toList();
}

class GrammarPage extends StatefulWidget {
  const GrammarPage({super.key});
  @override
  State<GrammarPage> createState() => _GrammarPageState();
}

class _GrammarPageState extends State<GrammarPage> {
  String level = '全部', query = '';
  @override
  Widget build(BuildContext context) {
    final lessons = filterGrammarLessons(level: level, query: query);
    return Scaffold(appBar: AppBar(title: const Text('语法课堂'), actions: [IconButton(tooltip: '语法统计', icon: const Icon(Icons.bar_chart), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GrammarStatsPage()))), IconButton(tooltip: '错题及收藏', icon: const Icon(Icons.bookmarks_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GrammarSavedPage())))]), body: ListView(padding: const EdgeInsets.all(16), children: [
      const MediaCourseBanner(title: '英语语法课程', subtitle: '按难度循序学习 · 示例课程', icon: Icons.school_outlined),
      const SizedBox(height: 12),
      TextField(onChanged: (v) => setState(() => query = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '搜索语法主题或中文', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: ['全部', 'A2', 'B1', 'B2'].map((v) => ChoiceChip(label: Text(v), selected: level == v, onSelected: (_) => setState(() => level = v))).toList()),
      const SizedBox(height: 8),
      Text('共 ${lessons.length} 个主题'),
      const SizedBox(height: 8),
      for (final lesson in lessons) MediaCourseTile(title: lesson.title, translation: lesson.translation, metadata: '${lesson.level} · ${grammarQuestionBank[lesson.title]?.length ?? 0} 道练习', icon: Icons.school_outlined, onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => GrammarDetailPage(lesson: lesson)))),
      if (lessons.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('没有匹配的语法主题')),
    ]));
  }
}

class GrammarDetailPage extends StatelessWidget {
  const GrammarDetailPage({super.key, required this.lesson});
  final GrammarLesson lesson;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('语法知识点')), body: ListView(padding: const EdgeInsets.all(20), children: [
    MediaCourseBanner(title: lesson.title, subtitle: '${lesson.translation} · ${lesson.level}', icon: Icons.school_outlined),
    const SizedBox(height: 16),
    Text('用法说明', style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 8),
    Text(lesson.summary, style: const TextStyle(height: 1.5)),
    const SizedBox(height: 12),
    FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => GrammarPracticePage(lesson: lesson))), icon: const Icon(Icons.quiz_outlined), label: const Text('开始语法练习')),
    const SizedBox(height: 16),
    Text('例句', style: Theme.of(context).textTheme.titleLarge),
    for (final example in lesson.examples) Card(elevation: 0, color: Theme.of(context).colorScheme.surfaceContainerLow, child: ListTile(leading: const Icon(Icons.check_circle_outline), title: Text(example, style: const TextStyle(height: 1.4)))),
  ]));
}

class GrammarQuestion {
  const GrammarQuestion(this.prompt, this.options, this.answerIndex, this.explanation);
  final String prompt, explanation;
  final List<String> options;
  final int answerIndex;
}

const grammarQuestionBank = <String, List<GrammarQuestion>>{
  'Present Simple': [
    GrammarQuestion('She ___ to school every day.', ['go', 'goes', 'going', 'gone'], 1, 'Use goes with the third-person singular subject she.'),
    GrammarQuestion('They ___ English on Mondays.', ['studies', 'studying', 'study', 'studied'], 2, 'Use the base verb with the subject they.'),
  ],
  'Present Continuous': [
    GrammarQuestion('I ___ reading a book now.', ['am', 'is', 'are', 'be'], 0, 'Use am with I in the present continuous.'),
    GrammarQuestion('Look! The children ___ playing.', ['is', 'am', 'are', 'be'], 2, 'Use are with the plural subject children.'),
  ],
  'Past Simple': [
    GrammarQuestion('We ___ London last year.', ['visit', 'visits', 'visited', 'visiting'], 2, 'Last year signals a completed past action.'),
    GrammarQuestion('He ___ home late yesterday.', ['come', 'comes', 'came', 'coming'], 2, 'The past form of come is came.'),
  ],
  'Present Perfect': [
    GrammarQuestion('She ___ finished her work.', ['have', 'has', 'having', 'is'], 1, 'Use has with she + past participle.'),
  ],
  'First Conditional': [
    GrammarQuestion('If it rains, we ___ at home.', ['stay', 'stayed', 'will stay', 'staying'], 2, 'The first conditional uses will + base verb in the result clause.'),
  ],
  'Passive Voice': [
    GrammarQuestion('English ___ in many countries.', ['speaks', 'is spoken', 'speaking', 'spoke'], 1, 'Passive voice uses be + past participle.'),
  ],
};

class GrammarPracticePage extends StatefulWidget {
  const GrammarPracticePage({super.key, required this.lesson});
  final GrammarLesson lesson;
  @override
  State<GrammarPracticePage> createState() => _GrammarPracticePageState();
}

class _GrammarPracticePageState extends State<GrammarPracticePage> {
  int index = 0, selected = -1, score = 0;
  bool submitted = false;
  bool favorite = false;
  late final questions = grammarQuestionBank[widget.lesson.title] ?? const <GrammarQuestion>[];

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) return Scaffold(appBar: AppBar(title: const Text('语法练习')), body: const Center(child: Text('该主题暂时没有练习题')));
    if (index >= questions.length) {
      return Scaffold(appBar: AppBar(title: const Text('练习结果')), body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('得分：$score / ${questions.length}', style: Theme.of(context).textTheme.headlineMedium),
        Text('正确率：${(score / questions.length * 100).round()}%'),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('完成')),
      ])));
    }
    final question = questions[index];
    return Scaffold(appBar: AppBar(title: Text('练习 ${index + 1} / ${questions.length}')), body: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LinearProgressIndicator(value: (index + 1) / questions.length, semanticsLabel: '练习进度'),
      const SizedBox(height: 12),
      Text(widget.lesson.title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      Text(question.prompt, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      for (var i = 0; i < question.options.length; i++)
        Card(color: submitted && i == question.answerIndex ? Theme.of(context).colorScheme.primaryContainer : null, child: ListTile(title: Text(question.options[i]), leading: Icon(selected == i ? Icons.radio_button_checked : Icons.radio_button_unchecked), onTap: submitted ? null : () => setState(() => selected = i))),
      TextButton.icon(onPressed: () async {
        final saved = await GrammarSavedStore.toggleFavorite(question.prompt);
        if (mounted) setState(() => favorite = saved);
      }, icon: Icon(favorite ? Icons.star : Icons.star_border), label: const Text('收藏或取消收藏')),
      if (submitted) Text('${selected == question.answerIndex ? '回答正确' : '回答错误'} · ${question.explanation}'),
      ]))),
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: FilledButton(onPressed: selected < 0 ? null : () => setState(() {
        if (!submitted) { submitted = true; GrammarStats.record(selected == question.answerIndex); if (selected == question.answerIndex) { score++; } else { GrammarSavedStore.recordWrong(question.prompt); } }
        else { index++; selected = -1; submitted = false; favorite = false; }
      }), child: Text(submitted ? (index + 1 == questions.length ? '查看结果' : '下一题') : '提交答案'))),
    ])));
  }
}

class GrammarSavedStore {
  static const favoritesKey = 'grammar_favorites_v1';
  static const wrongKey = 'grammar_wrong_v1';

  static Future<List<String>> read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? [];
  }

  static Future<bool> toggleFavorite(String prompt) async {
    final prefs = await SharedPreferences.getInstance();
    final items = (prefs.getStringList(favoritesKey) ?? []).toSet();
    final added = items.add(prompt);
    if (!added) { items.remove(prompt); }
    await prefs.setStringList(favoritesKey, items.toList());
    return added;
  }

  static Future<void> recordWrong(String prompt) async {
    final prefs = await SharedPreferences.getInstance();
    final items = (prefs.getStringList(wrongKey) ?? []).toSet()..add(prompt);
    await prefs.setStringList(wrongKey, items.toList());
  }
}

class GrammarSavedPage extends StatelessWidget {
  const GrammarSavedPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('错题及收藏')),
    body: FutureBuilder<List<List<String>>>(
      future: Future.wait([GrammarSavedStore.read(GrammarSavedStore.wrongKey), GrammarSavedStore.read(GrammarSavedStore.favoritesKey)]),
      builder: (context, snapshot) {
        if (snapshot.hasError) { return const Center(child: Text('读取失败')); }
        if (!snapshot.hasData) { return const Center(child: CircularProgressIndicator()); }
        final groups = snapshot.data!;
        return ListView(padding: const EdgeInsets.all(16), children: [
          for (var i = 0; i < groups.length; i++) ...[
            Text(i == 0 ? '错题' : '收藏', style: Theme.of(context).textTheme.titleLarge),
            if (groups[i].isEmpty) const ListTile(title: Text('暂无记录')),
            for (final q in grammarQuestionBank.values.expand((items) => items).where((q) => groups[i].contains(q.prompt)))
              ListTile(title: Text(q.prompt), subtitle: Text('${q.options[q.answerIndex]} · ${q.explanation}')),
          ],
        ]);
      },
    ),
  );
}

class GrammarStats {
  const GrammarStats(this.total, this.correct);
  final int total, correct;
  int get accuracy => total == 0 ? 0 : (correct * 100 / total).round();
  static const key = 'grammar_stats_v1';
  static Future<GrammarStats> load() async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(key) ?? [];
    if (values.length != 2) { return const GrammarStats(0, 0); }
    final total = int.tryParse(values[0]) ?? 0;
    final correct = int.tryParse(values[1]) ?? 0;
    if (total < 0 || correct < 0 || correct > total) { return const GrammarStats(0, 0); }
    return GrammarStats(total, correct);
  }

  static Future<void> pending = Future<void>.value();
  static Future<void> record(bool correct) {
    final next = pending.then((_) async {
      final previous = await load();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, ['${previous.total + 1}', '${previous.correct + (correct ? 1 : 0)}']);
    });
    pending = next.catchError((Object error) {});
    return next;
  }
}

class GrammarStatsPage extends StatelessWidget {
  const GrammarStatsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('语法学习统计')),
    body: FutureBuilder<GrammarStats>(
      future: GrammarStats.load(),
      builder: (context, snapshot) {
        if (snapshot.hasError) { return const Center(child: Text('读取统计失败')); }
        if (!snapshot.hasData) { return const Center(child: CircularProgressIndicator()); }
        final stats = snapshot.data!;
        return ListView(padding: const EdgeInsets.all(16), children: [
          ListTile(title: const Text('累计答题'), trailing: Text('${stats.total}')),
          ListTile(title: const Text('正确次数'), trailing: Text('${stats.correct}')),
          ListTile(title: const Text('错误次数'), trailing: Text('${stats.total - stats.correct}')),
          ListTile(title: const Text('正确率'), trailing: Text('${stats.accuracy}%')),
          LinearProgressIndicator(value: stats.accuracy / 100),
          if (stats.total == 0) const ListTile(title: Text('完成语法练习后显示统计')),
        ]);
      },
    ),
  );
}
