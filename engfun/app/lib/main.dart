import 'package:flutter/material.dart';
import 'data/repository.dart';
import 'reading.dart';

void main() => runApp(EngfunApp(repository: MockLearningRepository()));

class EngfunApp extends StatelessWidget {
  const EngfunApp({super.key, required this.repository});
  final LearningRepository repository;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Engfun',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xff635bff), useMaterial3: true),
    darkTheme: ThemeData(colorSchemeSeed: const Color(0xff635bff), brightness: Brightness.dark, useMaterial3: true),
    home: Shell(repository: repository),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.repository});
  final LearningRepository repository;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  late final Future<List<Course>> courses = widget.repository.recommendations();
  static const labels = ['首页', '学习', 'AI口语', '词汇', '我的'];
  static const features = ['视频精听', '每日时文', 'AI口语', '智能词汇', '听力训练', '语法课堂'];
  static const icons = [Icons.play_circle_outline, Icons.article_outlined, Icons.mic_none, Icons.menu_book, Icons.headphones, Icons.school_outlined];

  void openFeature(String name) => Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => name == '每日时文' ? const ReadingPage() : Scaffold(appBar: AppBar(title: Text(name)), body: const Center(child: Text('功能建设中 · 暂未接入服务'))),
  ));

  Widget home() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text('Good morning.', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
      const Text('每天进步一点点'),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: const Color(0xff4038ad), borderRadius: BorderRadius.circular(24)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("TODAY'S LEARNING", style: TextStyle(color: Colors.white70)),
          SizedBox(height: 12),
          Text('Make English Fun.', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('阅读 · 听力 · 口语 · 词汇', style: TextStyle(color: Colors.white)),
        ]),
      ),
      const SizedBox(height: 20),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.flag_outlined), const SizedBox(width: 8), Text('今日学习目标', style: Theme.of(context).textTheme.titleMedium)]),
        const SizedBox(height: 12),
        const Text('0 / 15 分钟 · 示例目标'),
        const SizedBox(height: 8),
        const LinearProgressIndicator(value: 0),
      ]))),
      const SizedBox(height: 20),
      Text('学习工具', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8, crossAxisSpacing: 8,
        childAspectRatio: 1.15,
        children: List.generate(features.length, (i) => Card(child: InkWell(
          onTap: () => openFeature(features[i]),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icons[i], size: 30), const SizedBox(height: 8), Text(features[i], textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge)]),
        ))),
      ),
      const SizedBox(height: 20),
      Text('今日推荐', style: Theme.of(context).textTheme.titleLarge),
      const Text('模拟教学资源'),
      FutureBuilder<List<Course>>(
        future: courses,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('加载失败');
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.isEmpty) return const Text('暂无推荐');
          return Column(children: snapshot.data!.map((c) => Card(child: ListTile(
            title: Text(c.title), subtitle: Text('${c.translation}\n${c.category} · ${c.level}'),
            trailing: const Icon(Icons.chevron_right), onTap: () => openFeature(c.category),
          ))).toList());
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(index == 0 ? 'Engfun' : labels[index])),
    body: index == 0 ? home() : index == 1 ? ListView(children: features.map((f) => ListTile(title: Text(f), onTap: () => openFeature(f))).toList()) : Center(child: Text('${labels[index]} · 功能建设中')),
    bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (i) => setState(() => index = i), destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), label: '首页'),
      NavigationDestination(icon: Icon(Icons.auto_stories_outlined), label: '学习'),
      NavigationDestination(icon: Icon(Icons.mic_none), label: 'AI口语'),
      NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: '词汇'),
      NavigationDestination(icon: Icon(Icons.person_outline), label: '我的'),
    ]),
  );
}
