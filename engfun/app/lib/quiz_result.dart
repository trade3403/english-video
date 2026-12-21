import 'package:flutter/material.dart';

/// Session results are distinct from the accumulated local statistics below.
class QuizResultPage extends StatelessWidget {
  const QuizResultPage({super.key, required this.title, required this.scoreLabel,
    required this.correct, required this.total, required this.statistics});
  final String title, scoreLabel;
  final int correct, total;
  final List<String> statistics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rate = correct / total;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.emoji_events_outlined, size: 42, color: colors.onPrimaryContainer),
              const SizedBox(height: 12),
              Text('本次练习已完成', style: theme.textTheme.titleMedium?.copyWith(color: colors.onPrimaryContainer)),
              const SizedBox(height: 12),
              Text(scoreLabel, style: theme.textTheme.headlineMedium?.copyWith(color: colors.onPrimaryContainer, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text('正确率：${(rate * 100).round()}%', style: TextStyle(color: colors.onPrimaryContainer)),
              const SizedBox(height: 8),
              ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
                value: rate, minHeight: 8, semanticsLabel: '本次练习正确率',
                color: colors.onPrimaryContainer, backgroundColor: colors.primary.withValues(alpha: 0.22),
              )),
              const SizedBox(height: 12),
              Text('本次错题：${total - correct} 道', style: TextStyle(color: colors.onPrimaryContainer)),
            ]),
          ),
          const SizedBox(height: 16),
          Card(elevation: 0, margin: EdgeInsets.zero, color: colors.surfaceContainerLow,
            child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('学习统计', style: theme.textTheme.titleMedium),
              for (final statistic in statistics) Padding(padding: const EdgeInsets.only(top: 12), child: Text(statistic)),
            ]))),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('完成'))),
      ])),
    );
  }
}
