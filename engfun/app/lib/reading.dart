import 'package:flutter/material.dart';
import 'video_study.dart';
import 'media_course_ui.dart';

class ReadingPage extends StatefulWidget {
  const ReadingPage({super.key});
  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> {
  bool bilingual = true;
  double fontSize = 18;
  static const paragraphs = [
    ('Artificial intelligence is changing how we learn and work.', '人工智能正在改变我们的学习和工作方式。'),
    ('New tools can help people practice skills and explore ideas.', '新工具可以帮助人们练习技能并探索想法。'),
    ('Learning to use these tools responsibly is important.', '学习如何负责任地使用这些工具很重要。'),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('每日时文')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const MediaCourseBanner(title: 'How AI Changes Our Lives', subtitle: 'B1 · 示例文章 · 非实时新闻', icon: Icons.menu_book),
      const SizedBox(height: 12),
      if (bilingual) Text('人工智能如何改变生活', style: Theme.of(context).textTheme.titleLarge),
      Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Column(children: [
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('显示中文译文'), value: bilingual, onChanged: (v) => setState(() => bilingual = v)),
          Row(children: [const Text('字号'), Expanded(child: Slider(value: fontSize, min: 16, max: 26, divisions: 5, label: fontSize.round().toString(), onChanged: (v) => setState(() => fontSize = v)))]),
        ])),
      ),
      const SizedBox(height: 16),
      Text('英文精读 · 3 段', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final p in paragraphs)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SelectableText(p.$1, style: TextStyle(fontSize: fontSize, height: 1.6)),
            if (bilingual) ...[
              const SizedBox(height: 8),
              Text(p.$2, style: TextStyle(fontSize: fontSize - 2, height: 1.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ]),
        ),
      const Divider(),
      Text('重点词汇', style: Theme.of(context).textTheme.titleLarge),
      ListTile(title: const Text('responsibly'), subtitle: const Text('adv. 负责任地'), trailing: Icon(videoStudy.favorites.contains('responsibly') ? Icons.bookmark : Icons.bookmark_border), onTap: () async { videoStudy.addWord('responsibly', '负责任地'); await showWordLookup(context, 'responsibly', videoStudy); if (context.mounted) setState(() {}); }),
    ]),
  );
}
