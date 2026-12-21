import 'package:flutter/material.dart';
import 'video_study.dart';
import 'vocabulary_review.dart';
import 'vocabulary_quiz.dart';

class VocabularyEntry {
  const VocabularyEntry(this.word, this.phonetic, this.part, this.meaning, this.example, this.translation, this.level);
  final String word, phonetic, part, meaning, example, translation, level;
}

const vocabularyEntries = [
  VocabularyEntry('learn', '/lɜːn/', 'v.', '学习', 'We learn something new every day.', '我们每天学习新知识。', 'A2'),
  VocabularyEntry('welcome', '/ˈwelkəm/', 'v.', '欢迎', 'Welcome to our lesson.', '欢迎来到我们的课程。', 'A2'),
  VocabularyEntry('repeat', '/rɪˈpiːt/', 'v.', '重复', 'Repeat the sentence slowly.', '慢慢重复这个句子。', 'A2'),
  VocabularyEntry('carefully', '/ˈkeəfəli/', 'adv.', '仔细地', 'Listen carefully to the speaker.', '仔细听讲话者说话。', 'B1'),
  VocabularyEntry('explore', '/ɪkˈsplɔː/', 'v.', '探索', 'Explore new ideas.', '探索新的想法。', 'B1'),
  VocabularyEntry('responsibly', '/rɪˈspɒnsəbli/', 'adv.', '负责任地', 'Use technology responsibly.', '负责任地使用技术。', 'B2'),
];

List<VocabularyEntry> searchVocabulary(String query, String level) {
  final q = query.trim().toLowerCase();
  return vocabularyEntries.where((e) => (level == '全部' || e.level == level) && (e.word.contains(q) || e.meaning.contains(q))).toList();
}

class VocabularyPage extends StatefulWidget {
  const VocabularyPage({super.key});
  @override
  State<VocabularyPage> createState() => _VocabularyPageState();
}

class _VocabularyPageState extends State<VocabularyPage> {
  String query = '', level = '全部';
  final search = TextEditingController();
  @override
  void dispose() { search.dispose(); super.dispose(); }
  Future<void> open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) { setState(() {}); }
  }
  @override
  Widget build(BuildContext context) {
    final entries = searchVocabulary(query, level);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('智能词汇', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const Text('本地示例词库 · 暂未连接在线词典'),
      const SizedBox(height: 16),
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xff183f80), Color(0xff477bb5)])), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('我的词汇进度', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        Wrap(spacing: 24, runSpacing: 12, children: [
          _metric('已收藏', '${videoStudy.favorites.length}'),
          _metric('待复习', '${videoStudy.dueWords().length}'),
          _metric('测试正确率', videoStudy.quizAttempts == 0 ? '—' : '${(videoStudy.quizAccuracy * 100).round()}%'),
        ]),
      ])),
      const SizedBox(height: 12),
      ListTile(leading: const Icon(Icons.quiz_outlined), title: const Text('单词测试'), subtitle: Text('累计 ${videoStudy.quizAttempts} 题 · 正确率 ${videoStudy.quizAttempts == 0 ? '—' : '${(videoStudy.quizAccuracy * 100).toStringAsFixed(0)}%'}'), trailing: const Icon(Icons.chevron_right), onTap: () => open(VocabularyQuizPage(store: videoStudy))),
      ListTile(leading: const Icon(Icons.auto_awesome), title: const Text('开始智能复习'), subtitle: Text('${videoStudy.dueWords().length} 个单词待复习'), trailing: const Icon(Icons.chevron_right), onTap: () => open(VocabularyReviewPage(store: videoStudy))),
      const SizedBox(height: 12),
      TextField(controller: search, onChanged: (value) => setState(() => query = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '搜索英文或中文', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: ['全部', 'A2', 'B1', 'B2'].map((value) => ChoiceChip(label: Text(value), selected: level == value, onSelected: (_) => setState(() => level = value))).toList()),
      const SizedBox(height: 8),
      Text('共 ${entries.length} 个单词 · 收藏 ${videoStudy.favorites.length} 个'),
      if (videoStudy.favorites.isNotEmpty) Wrap(spacing: 8, children: [for (final word in videoStudy.favorites) ActionChip(avatar: const Icon(Icons.bookmark, size: 16), label: Text(word), onPressed: () { setState(() { query = word; search.text = word; }); })]),
      if (entries.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('暂无匹配单词'))),
      for (final entry in entries) Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(color: Theme.of(context).colorScheme.surfaceContainerLow, borderRadius: BorderRadius.circular(16), child: ListTile(
        title: Text(entry.word, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${entry.part} ${entry.meaning} · ${entry.level}'),
        trailing: IconButton(tooltip: videoStudy.favorites.contains(entry.word) ? '取消收藏 ${entry.word}' : '收藏 ${entry.word}', icon: Icon(videoStudy.favorites.contains(entry.word) ? Icons.bookmark : Icons.bookmark_border), onPressed: () => setState(() { videoStudy.toggle(entry.word); })),
        onTap: () => open(VocabularyDetail(entry: entry)),
      ))),
    ]);
  }
}

Widget _metric(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
  Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
  Text(label, style: const TextStyle(color: Colors.white70)),
]);

class VocabularyDetail extends StatefulWidget {
  const VocabularyDetail({super.key, required this.entry});
  final VocabularyEntry entry;
  @override
  State<VocabularyDetail> createState() => _VocabularyDetailState();
}

class _VocabularyDetailState extends State<VocabularyDetail> {
  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final saved = videoStudy.favorites.contains(entry.word);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(appBar: AppBar(title: const Text('单词详情')), body: ListView(padding: const EdgeInsets.all(20), children: [
      Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(entry.level, style: TextStyle(color: colors.onPrimaryContainer)),
        const SizedBox(height: 8),
        Text(entry.word, style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold, color: colors.onPrimaryContainer)),
        Text(entry.phonetic, style: TextStyle(color: colors.onPrimaryContainer, fontFamilyFallback: const ['EngfunIPA', 'Roboto', 'sans-serif'])),
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: () => setState(() { videoStudy.toggle(entry.word); }), icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border), label: Text(saved ? '取消收藏' : '收藏单词')),
      ])),
      const SizedBox(height: 24),
      Text('释义', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: colors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)), child: Text('${entry.part} ${entry.meaning}', style: Theme.of(context).textTheme.titleMedium)),
      const SizedBox(height: 24),
      Text('例句', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: colors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(entry.example, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Text(entry.translation, style: TextStyle(color: colors.onSurfaceVariant)),
      ])),
      const SizedBox(height: 16),
      const Text('本地示例释义与例句'),
    ]));
  }
}
