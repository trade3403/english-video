import 'package:flutter/material.dart';
import 'video_study.dart';

class VocabularyReviewPage extends StatefulWidget {
  const VocabularyReviewPage({super.key, required this.store});
  final VideoStudyStore store;
  @override
  State<VocabularyReviewPage> createState() => _VocabularyReviewPageState();
}

class _VocabularyReviewPageState extends State<VocabularyReviewPage> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final due = widget.store.dueWords();
    if (due.isEmpty) return Scaffold(appBar: AppBar(title: const Text('单词复习')), body: const Center(child: Text('今天没有到期单词')));
    final word = due[index.clamp(0, due.length - 1)];
    return Scaffold(appBar: AppBar(title: Text('复习 ${index + 1} / ${due.length}')), body: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(word, style: Theme.of(context).textTheme.headlineLarge),
      Text(widget.store.lookup(word) ?? ''),
      const SizedBox(height: 24),
      const Text('回忆起这个单词了吗？'),
      Wrap(spacing: 8, children: [
        for (final grade in ReviewGrade.values)
          FilledButton.tonal(onPressed: () { widget.store.gradeWord(word, grade); setState(() { index = index >= widget.store.dueWords().length ? 0 : index; }); }, child: Text(switch (grade) { ReviewGrade.again => '忘记了', ReviewGrade.hard => '困难', ReviewGrade.good => '记得', ReviewGrade.easy => '简单' })),
      ]),
    ])));
  }
}
