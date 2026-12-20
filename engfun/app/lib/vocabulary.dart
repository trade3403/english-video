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
  @override
  Widget build(BuildContext context) {
    final entries = searchVocabulary(query, level);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('智能词汇', style: Theme.of(context).textTheme.headlineSmall),
      const Text('本地示例词库 · 暂未连接在线词典'),
      ListTile(leading: const Icon(Icons.quiz_outlined), title: const Text('单词测试'), subtitle: Text('累计 ${videoStudy.quizAttempts} 题 · 正确率 ${(videoStudy.quizAccuracy * 100).toStringAsFixed(0)}%'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => VocabularyQuizPage(store: videoStudy)))),
      ListTile(leading: const Icon(Icons.auto_awesome), title: const Text('开始智能复习'), subtitle: Text('${videoStudy.dueWords().length} 个单词待复习'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => VocabularyReviewPage(store: videoStudy)))),
      const SizedBox(height: 12),
      TextField(onChanged: (value) => setState(() => query = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '搜索英文或中文', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: ['全部', 'A2', 'B1', 'B2'].map((value) => ChoiceChip(label: Text(value), selected: level == value, onSelected: (_) => setState(() => level = value))).toList()),
      const SizedBox(height: 8),
      Text('共 ${entries.length} 个单词 · 收藏 ${videoStudy.favorites.length} 个'),
      if (videoStudy.favorites.isNotEmpty) Wrap(spacing: 8, children: [for (final word in videoStudy.favorites) ActionChip(avatar: const Icon(Icons.bookmark, size: 16), label: Text(word), onPressed: () { setState(() => query = word); })]),
      if (entries.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('暂无匹配单词'))),
      for (final entry in entries) Card(child: ListTile(title: Text(entry.word), subtitle: Text('${entry.part} ${entry.meaning}'), trailing: Text(entry.level), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => VocabularyDetail(entry: entry))))),
    ]);
  }
}

class VocabularyDetail extends StatelessWidget {
  const VocabularyDetail({super.key, required this.entry});
  final VocabularyEntry entry;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('单词详情')), body: ListView(padding: const EdgeInsets.all(20), children: [
    Text(entry.word, style: Theme.of(context).textTheme.headlineLarge),
    Text(entry.phonetic),
    const SizedBox(height: 12),
    Text('${entry.part} ${entry.meaning} · ${entry.level}'),
    const Divider(),
    Text('例句', style: Theme.of(context).textTheme.titleMedium),
    Text(entry.example),
    Text(entry.translation),
  ]));
}
