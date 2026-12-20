import 'package:flutter/material.dart';

class ListeningLesson {
  const ListeningLesson({required this.title, required this.translation, required this.category, required this.level, required this.duration, required this.description});
  final String title, translation, category, level, duration, description;
}

const listeningLessons = [
  ListeningLesson(title: 'At the Coffee Shop', translation: '在咖啡店', category: '日常生活', level: 'A2', duration: '03:20', description: 'Practice ordering drinks and speaking politely.'),
  ListeningLesson(title: 'A Trip to the Museum', translation: '博物馆之旅', category: '日常生活', level: 'B1', duration: '04:10', description: 'Listen for directions, places and details.'),
  ListeningLesson(title: 'How Rainforests Work', translation: '热带雨林如何运作', category: '自然科学', level: 'B2', duration: '05:45', description: 'Understand facts about ecosystems and wildlife.'),
  ListeningLesson(title: 'The Solar System', translation: '太阳系', category: '自然科学', level: 'B1', duration: '04:35', description: 'Learn key vocabulary about planets and space.'),
  ListeningLesson(title: 'First Day at Work', translation: '工作第一天', category: '职场英语', level: 'B1', duration: '03:55', description: 'Follow a workplace introduction and conversation.'),
];

List<ListeningLesson> filterListeningLessons({String category = '全部', String level = '全部', String query = ''}) {
  final q = query.trim().toLowerCase();
  return listeningLessons.where((lesson) =>
    (category == '全部' || lesson.category == category) &&
    (level == '全部' || lesson.level == level) &&
    (q.isEmpty || lesson.title.toLowerCase().contains(q) || lesson.translation.contains(q))
  ).toList();
}

class ListeningPage extends StatefulWidget {
  const ListeningPage({super.key});
  @override
  State<ListeningPage> createState() => _ListeningPageState();
}

class _ListeningPageState extends State<ListeningPage> {
  String category = '全部', level = '全部', query = '';
  @override
  Widget build(BuildContext context) {
    final lessons = filterListeningLessons(category: category, level: level, query: query);
    return Scaffold(appBar: AppBar(title: const Text('听力训练')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Text('听力课程', style: Theme.of(context).textTheme.headlineSmall),
      const Text('分级听力练习 · 示例课程'),
      const SizedBox(height: 12),
      TextField(onChanged: (v) => setState(() => query = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '搜索听力课程', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: ['全部', '日常生活', '自然科学', '职场英语'].map((v) => ChoiceChip(label: Text(v), selected: category == v, onSelected: (_) => setState(() => category = v))).toList()),
      Wrap(spacing: 8, children: ['全部', 'A2', 'B1', 'B2'].map((v) => ChoiceChip(label: Text(v), selected: level == v, onSelected: (_) => setState(() => level = v))).toList()),
      const SizedBox(height: 8),
      Text('找到 ${lessons.length} 节课程'),
      if (lessons.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('没有符合条件的课程'))),
      for (final lesson in lessons) Card(child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.headphones)),
        title: Text(lesson.title),
        subtitle: Text('${lesson.translation}\n${lesson.category} · ${lesson.level} · ${lesson.duration}'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ListeningDetailPage(lesson: lesson))),
      )),
    ]));
  }
}

class ListeningDetailPage extends StatelessWidget {
  const ListeningDetailPage({super.key, required this.lesson});
  final ListeningLesson lesson;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('听力课程详情')), body: ListView(padding: const EdgeInsets.all(20), children: [
    Container(height: 180, decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.headphones, size: 72)),
    const SizedBox(height: 20),
    Text(lesson.title, style: Theme.of(context).textTheme.headlineSmall),
    Text(lesson.translation),
    Text('${lesson.category} · ${lesson.level} · ${lesson.duration}'),
    const SizedBox(height: 12),
    Text(lesson.description),
    const Divider(),
    const Text('音频播放器将在 F06.2 接入。'),
  ]));
}
