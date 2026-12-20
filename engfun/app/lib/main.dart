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
    theme: ThemeData(colorSchemeSeed: const Color(0xff2563c9), useMaterial3: true),
    darkTheme: ThemeData(colorSchemeSeed: const Color(0xff2563c9), brightness: Brightness.dark, useMaterial3: true),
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

  static const featureColors = [Color(0xff7856df), Color(0xff2875dc), Color(0xff159e79), Color(0xffe99a26), Color(0xff8960d9), Color(0xff168ca6)];

  Widget section(String title, String feature, List<Course> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
        TextButton(onPressed: () => openFeature(feature), child: const Text('查看全部 ›')),
      ]),
      for (final c in items) InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openFeature(c.category),
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
          Container(width: 112, height: 82, decoration: BoxDecoration(
            gradient: LinearGradient(colors: c.category == '每日时文' ? [const Color(0xff123b62), const Color(0xff58a8c5)] : [const Color(0xff101d48), const Color(0xff586ba3)]),
            borderRadius: BorderRadius.circular(14)),
            child: Icon(c.category == '每日时文' ? Icons.auto_awesome : Icons.public, color: Colors.white, size: 38)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(c.translation),
            const SizedBox(height: 5),
            Text('${c.level} · 示例资源', style: Theme.of(context).textTheme.bodySmall),
          ])),
        ])),
      ),
      const Divider(height: 24),
    ],
  );

  Widget home() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
    children: [
      Text('Good morning.', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text('每天进步一点点', style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: 18),
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xff183f80), Color(0xff477bb5)]), borderRadius: BorderRadius.circular(22)),
        child: Stack(children: [
          const Positioned(right: -12, bottom: -25, child: Icon(Icons.landscape_outlined, size: 175, color: Color(0x337fffff))),
          Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("TODAY'S LEARNING", style: TextStyle(color: Colors.white70, letterSpacing: 1)),
            const SizedBox(height: 8),
            const Text('开启今日英语学习', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('阅读 · 听力 · 口语 · 词汇', style: TextStyle(color: Colors.white)),
            const SizedBox(height: 14),
            const LinearProgressIndicator(value: 0, color: Colors.white, backgroundColor: Colors.white24),
            const SizedBox(height: 8),
            const Text('今日学习计划 · 0 / 15 分钟', style: TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            FilledButton(onPressed: () => openFeature('每日时文'), style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xff183f80)), child: const Text('今日时文 →')),
          ])),
        ]),
      ),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 1.35,
        children: List.generate(features.length, (i) => InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openFeature(features[i]),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icons[i], size: 30, color: featureColors[i]),
            const SizedBox(height: 8),
            Text(features[i], textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge),
          ]),
        )),
      ),
      const SizedBox(height: 12),
      FutureBuilder<List<Course>>(
        future: courses,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('加载失败');
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.isEmpty) return const Text('暂无推荐');
          return Column(children: [
            section('每日时文', '每日时文', snapshot.data!.where((c) => c.category == '每日时文').toList()),
            section('视频推荐', '视频精听', snapshot.data!.where((c) => c.category == '视频精听').toList()),
          ]);
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: index == 0 ? const Row(children: [Icon(Icons.language, color: Color(0xff2563c9)), SizedBox(width: 8), Text('Engfun', style: TextStyle(fontWeight: FontWeight.bold))]) : Text(labels[index]), actions: index == 0 ? [IconButton(tooltip: '搜索', onPressed: () => openFeature('搜索'), icon: const Icon(Icons.search)), IconButton(tooltip: '消息', onPressed: () => openFeature('消息'), icon: const Icon(Icons.notifications_none))] : null),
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
