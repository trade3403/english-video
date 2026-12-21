import 'package:flutter/material.dart';
import 'grammar.dart';
import 'video_study.dart';

class LearningHistoryPage extends StatelessWidget {
  const LearningHistoryPage({super.key, this.store});
  final VideoStudyStore? store;
  @override
  Widget build(BuildContext context) {
    final study = store ?? videoStudy;
    return Scaffold(
      appBar: AppBar(title: const Text('学习记录')),
      body: FutureBuilder<GrammarStats>(
        future: GrammarStats.load(),
        builder: (context, snapshot) {
          final grammar = snapshot.data;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text('累计学习概览', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('本地累计记录，不包含未记录的阅读或口语学习时长。'),
            const SizedBox(height: 12),
            Card(elevation: 0, color: Theme.of(context).colorScheme.primaryContainer, child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('视频学习课程', style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer)),
              Text('${study.history.length}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Theme.of(context).colorScheme.onPrimaryContainer)),
              const SizedBox(height: 12),
              Text('收藏单词', style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer)),
              Text('${study.favorites.length}', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Theme.of(context).colorScheme.onPrimaryContainer)),
            ]))),
            const SizedBox(height: 12),
            Text('答题记录', style: Theme.of(context).textTheme.titleMedium),
            Card(elevation: 0, color: Theme.of(context).colorScheme.surfaceContainerLow, child: Column(children: [
              ListTile(title: const Text('词汇答题'), subtitle: Text('正确 ${study.quizCorrect} 题'), trailing: Text('${study.quizAttempts} 题')),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(title: const Text('听力答题'), subtitle: Text('正确 ${study.listeningCorrect} 题'), trailing: Text('${study.listeningAttempts} 题')),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(title: const Text('语法答题'), subtitle: Text(grammar == null ? (snapshot.hasError ? '读取失败' : '读取中') : '正确 ${grammar.correct} 题'), trailing: Text(grammar == null ? '—' : '${grammar.total} 题')),
            ])),
            const SizedBox(height: 16),
            Text('视频学习进度', style: Theme.of(context).textTheme.titleLarge),
            if (study.history.isEmpty) const ListTile(title: Text('暂无视频学习记录')),
            for (final entry in study.history.entries) Card(elevation: 0, color: Theme.of(context).colorScheme.surfaceContainerLow, child: ListTile(leading: const Icon(Icons.play_circle_outline), title: Text(entry.key), subtitle: Text('上次位置：${entry.value.inSeconds} 秒'))),
          ]);
        },
      ),
    );
  }
}
