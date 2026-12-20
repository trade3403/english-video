import 'package:flutter/material.dart';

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
    return Scaffold(appBar: AppBar(title: const Text('语法课堂')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Text('英语语法课程', style: Theme.of(context).textTheme.headlineSmall),
      const Text('按难度循序学习 · 示例课程'),
      const SizedBox(height: 12),
      TextField(onChanged: (v) => setState(() => query = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '搜索语法主题或中文', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: ['全部', 'A2', 'B1', 'B2'].map((v) => ChoiceChip(label: Text(v), selected: level == v, onSelected: (_) => setState(() => level = v))).toList()),
      Text('共 ${lessons.length} 个主题'),
      for (final lesson in lessons) Card(child: ListTile(title: Text(lesson.title), subtitle: Text('${lesson.translation} · ${lesson.level}'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => GrammarDetailPage(lesson: lesson))))),
      if (lessons.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('没有匹配的语法主题')),
    ]));
  }
}

class GrammarDetailPage extends StatelessWidget {
  const GrammarDetailPage({super.key, required this.lesson});
  final GrammarLesson lesson;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('语法知识点')), body: ListView(padding: const EdgeInsets.all(20), children: [
    Text(lesson.title, style: Theme.of(context).textTheme.headlineMedium),
    Text('${lesson.translation} · ${lesson.level}'),
    const Divider(),
    Text('用法说明', style: Theme.of(context).textTheme.titleMedium),
    Text(lesson.summary),
    const SizedBox(height: 16),
    Text('例句', style: Theme.of(context).textTheme.titleMedium),
    for (final example in lesson.examples) ListTile(leading: const Icon(Icons.check_circle_outline), title: Text(example)),
  ]));
}
