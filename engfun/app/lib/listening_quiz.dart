import 'package:flutter/material.dart';
import 'listening.dart';
import 'video_study.dart';

class ListeningQuestion {
  const ListeningQuestion(this.prompt, this.options, this.answerIndex, this.explanation);
  final String prompt, explanation;
  final List<String> options;
  final int answerIndex;
}

const listeningQuestionBank = <String, List<ListeningQuestion>>{
  'At the Coffee Shop': [
    ListeningQuestion('What would the customer like?', ['A cup of coffee', 'A glass of water', 'A sandwich', 'A cup of tea'], 0, 'The customer orders a cup of coffee.'),
    ListeningQuestion('How would the customer like the coffee?', ['Without milk', 'With milk', 'Iced', 'Very hot'], 1, 'The customer asks for milk.'),
    ListeningQuestion('Where does the conversation take place?', ['At a station', 'At a school', 'At a coffee shop', 'At a hotel'], 2, 'The conversation is at a coffee shop.'),
  ],
  'A Trip to the Museum': [
    ListeningQuestion('Where are the speakers going?', ['A museum', 'A library', 'A cinema', 'A park'], 0, 'They are planning a museum visit.'),
    ListeningQuestion('What are they discussing?', ['A meal', 'Directions and tickets', 'A sports game', 'A new job'], 1, 'They discuss how to get there and tickets.'),
  ],
  'How Rainforests Work': [
    ListeningQuestion('What is the main topic?', ['Deserts', 'Ocean currents', 'Rainforest ecosystems', 'Space travel'], 2, 'The lesson introduces rainforest ecosystems.'),
  ],
};

class ListeningQuizPage extends StatefulWidget {
  const ListeningQuizPage({super.key, required this.lesson});
  final ListeningLesson lesson;
  @override
  State<ListeningQuizPage> createState() => _ListeningQuizPageState();
}

class _ListeningQuizPageState extends State<ListeningQuizPage> {
  int index = 0, selected = -1, score = 0;
  bool submitted = false;
  final store = videoStudy;
  late final List<ListeningQuestion> questions = listeningQuestionBank[widget.lesson.title] ?? const [
    ListeningQuestion('What is the best listening strategy?', ['Listen for key information', 'Ignore the speaker', 'Skip every sentence', 'Do not check details'], 0, 'Focus on key information and supporting details.'),
  ];

  @override
  Widget build(BuildContext context) {
    if (index >= questions.length) {
      return Scaffold(appBar: AppBar(title: const Text('练习结果')), body: SafeArea(child: ListView(padding: const EdgeInsets.all(24), children: [
        const Icon(Icons.emoji_events_outlined, size: 64),
        const SizedBox(height: 16),
        Text('得分：$score / ${questions.length}', style: Theme.of(context).textTheme.headlineMedium),
        Text('正确率：${(score / questions.length * 100).round()}%'),
        Text('累计听力正确率：${(store.listeningAccuracy * 100).round()}%'),
        Text('本课程错题：${store.listeningWrongAnswers.entries.where((e) => e.key.startsWith('${widget.lesson.title}::')).length} 条'),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('完成')),
      ])));
    }
    final q = questions[index];
    return Scaffold(appBar: AppBar(title: Text('听力练习 ${index + 1} / ${questions.length}')), body: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
      LinearProgressIndicator(value: (index + 1) / questions.length, semanticsLabel: '答题进度'),
      const SizedBox(height: 16),
      Text(widget.lesson.title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 20),
      Text(q.prompt, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      for (var i = 0; i < q.options.length; i++) Card(elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: selected == i ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant)), color: submitted && i == q.answerIndex ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerLow, child: ListTile(title: Text(q.options[i]), leading: Icon(submitted && i == q.answerIndex ? Icons.check_circle_outline : selected == i ? Icons.radio_button_checked : Icons.radio_button_unchecked), onTap: submitted ? null : () => setState(() => selected = i))),
      if (submitted) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('${selected == q.answerIndex ? '回答正确' : '回答错误'} · ${q.explanation}')),
      ])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: FilledButton(onPressed: selected < 0 ? null : () => setState(() {
        if (!submitted) { submitted = true; final ok = selected == q.answerIndex; store.recordListeningAnswer(widget.lesson.title, q.prompt, ok); if (ok) { score++; } }
        else { index++; selected = -1; submitted = false; }
      }), child: Text(submitted ? (index + 1 == questions.length ? '查看结果' : '下一题') : '提交答案'))),
    ])));
  }
}
