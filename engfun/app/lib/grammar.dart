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
    return Scaffold(appBar: AppBar(title: Text('练习 ${index + 1} / ${questions.length}')), body: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(widget.lesson.title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 24),
      Text(question.prompt, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      for (var i = 0; i < question.options.length; i++)
        Card(color: submitted && i == question.answerIndex ? Theme.of(context).colorScheme.primaryContainer : null, child: ListTile(title: Text(question.options[i]), leading: Icon(selected == i ? Icons.radio_button_checked : Icons.radio_button_unchecked), onTap: submitted ? null : () => setState(() => selected = i))),
      if (submitted) Text('${selected == question.answerIndex ? '回答正确' : '回答错误'} · ${question.explanation}'),
      const Spacer(),
      FilledButton(onPressed: selected < 0 ? null : () => setState(() {
        if (!submitted) { submitted = true; if (selected == question.answerIndex) { score++; } }
        else { index++; selected = -1; submitted = false; }
      }), child: Text(submitted ? (index + 1 == questions.length ? '查看结果' : '下一题') : '提交答案')),
    ])));
  }
}
