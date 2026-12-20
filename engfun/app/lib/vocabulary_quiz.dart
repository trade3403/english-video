import 'package:flutter/material.dart';
import 'video_study.dart';

class QuizQuestion {
  const QuizQuestion(this.word, this.options, this.correctIndex);
  final String word;
  final List<String> options;
  final int correctIndex;
}
const quizQuestions = [
  QuizQuestion('learn', ['学习', '欢迎', '重复', '探索'], 0),
  QuizQuestion('welcome', ['仔细地', '欢迎', '课程', '句子'], 1),
  QuizQuestion('repeat', ['探索', '新的', '重复', '一起'], 2),
  QuizQuestion('carefully', ['仔细地', '学习', '欢迎', '听'], 0),
  QuizQuestion('explore', ['重复', '探索', '课程', '负责任地'], 1),
];

class VocabularyQuizPage extends StatefulWidget {
  const VocabularyQuizPage({super.key, required this.store});
  final VideoStudyStore store;
  @override
  State<VocabularyQuizPage> createState() => _VocabularyQuizPageState();
}
class _VocabularyQuizPageState extends State<VocabularyQuizPage> {
  int index = 0, selected = -1, correct = 0;
  bool answered = false;
  @override
  Widget build(BuildContext context) {
    if (index >= quizQuestions.length) {
      return Scaffold(appBar: AppBar(title: const Text('测试结果')), body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('本次正确 $correct / ${quizQuestions.length}', style: Theme.of(context).textTheme.headlineSmall),
        Text('累计正确率 ${(widget.store.quizAccuracy * 100).toStringAsFixed(0)}%'),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('完成')),
      ])));
    }
    final q = quizQuestions[index];
    return Scaffold(appBar: AppBar(title: Text('单词测试 ${index + 1} / ${quizQuestions.length}')), body: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('选择正确的中文释义', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 24),
      Text(q.word, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineLarge),
      const SizedBox(height: 20),
      for (var i = 0; i < q.options.length; i++) Card(color: answered && i == q.correctIndex ? Theme.of(context).colorScheme.primaryContainer : null, child: ListTile(title: Text(q.options[i]), leading: Icon(selected == i ? Icons.radio_button_checked : Icons.radio_button_unchecked), onTap: answered ? null : () => setState(() => selected = i))),
      if (answered) Text(selected == q.correctIndex ? '回答正确' : '回答错误，已加入复习队列'),
      const Spacer(),
      FilledButton(onPressed: selected < 0 ? null : () { if (!answered) { final ok = selected == q.correctIndex; widget.store.recordQuizAnswer(q.word, ok); if (ok) { correct++; } setState(() => answered = true); } else { setState(() { index++; selected = -1; answered = false; }); } }, child: Text(answered ? (index + 1 == quizQuestions.length ? '查看结果' : '下一题') : '提交答案')),
    ])));
  }
}
