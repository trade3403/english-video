import 'package:flutter/material.dart';
import 'video_study.dart';

class VocabularyReviewPage extends StatefulWidget {
  const VocabularyReviewPage({super.key, required this.store});
  final VideoStudyStore store;
  @override
  State<VocabularyReviewPage> createState() => _VocabularyReviewPageState();
}

class _VocabularyReviewPageState extends State<VocabularyReviewPage> {
  bool revealed = false;
  int completed = 0;

  @override
  Widget build(BuildContext context) {
    final due = widget.store.dueWords();
    final colors = Theme.of(context).colorScheme;
    return Scaffold(appBar: AppBar(title: const Text('单词复习')), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('间隔复习', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: colors.onPrimaryContainer)),
        const SizedBox(height: 8),
        Text('本次已复习 $completed · 当前到期 ${due.length}', style: TextStyle(color: colors.onPrimaryContainer)),
        const SizedBox(height: 8),
        Text('仅收藏单词进入到期队列', style: TextStyle(color: colors.onPrimaryContainer)),
      ])),
      const SizedBox(height: 20),
      if (due.isEmpty) ...[
        const Icon(Icons.check_circle_outline, size: 60),
        const SizedBox(height: 12),
        const Text('今天没有到期单词', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        const Text('可返回词汇页收藏单词，或在下次到期时复习。', textAlign: TextAlign.center),
      ] else ...[
        Card(elevation: 0, color: colors.surfaceContainerLow, child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [
          Text(due.first, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 16),
          if (revealed) Text(widget.store.lookup(due.first) ?? '暂无释义', style: Theme.of(context).textTheme.titleLarge)
          else const Text('先尝试回忆中文释义'),
          const SizedBox(height: 12),
          if (!revealed) FilledButton(onPressed: () => setState(() => revealed = true), child: const Text('显示释义')),
        ]))),
        if (revealed) ...[
          const SizedBox(height: 16),
          const Text('根据记忆程度安排下一次复习'),
          const SizedBox(height: 8),
          for (final grade in ReviewGrade.values)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: FilledButton.tonal(onPressed: () {
              widget.store.gradeWord(due.first, grade);
              setState(() { completed++; revealed = false; });
            }, child: Text(switch (grade) { ReviewGrade.again => '忘记了 · 10分钟后', ReviewGrade.hard => '困难', ReviewGrade.good => '记得', ReviewGrade.easy => '简单' }))),
        ],
      ],
    ])));
  }
}
