import 'package:flutter/material.dart';
import 'video_study.dart';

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
      const Text('B1 · 示例文章 · 非实时新闻'),
      Text('How AI Changes Our Lives', style: Theme.of(context).textTheme.headlineMedium),
      if (bilingual) const Text('人工智能如何改变生活'),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('显示中文译文'), value: bilingual, onChanged: (v) => setState(() => bilingual = v)),
      Row(children: [const Text('字号'), Expanded(child: Slider(value: fontSize, min: 16, max: 26, divisions: 5, onChanged: (v) => setState(() => fontSize = v)))]),
      for (final p in paragraphs) ...[
        SelectableText(p.$1, style: TextStyle(fontSize: fontSize, height: 1.6)),
        if (bilingual) Padding(padding: const EdgeInsets.only(top: 8), child: Text(p.$2, style: TextStyle(fontSize: fontSize - 2, color: Theme.of(context).colorScheme.onSurfaceVariant))),
        const SizedBox(height: 24),
      ],
      const Divider(),
      const Text('重点词汇'),
      ListTile(title: const Text('responsibly'), subtitle: const Text('adv. 负责任地'), onTap: () => showDialog<void>(context: context, builder: (context) => AlertDialog(title: const Text('responsibly'), content: const Text('adv. 负责任地\nUse AI responsibly.\n负责任地使用人工智能。'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭'))]))),
    ]),
  );
}
