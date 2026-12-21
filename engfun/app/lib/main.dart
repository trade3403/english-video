import 'package:flutter/material.dart';
import 'data/repository.dart';
import 'reading.dart';
import 'video.dart';
import 'vocabulary.dart';
import 'video_study.dart';
import 'listening.dart';
import 'speaking.dart';
import 'grammar.dart';
import 'profile.dart';
import 'study_plan.dart';
import 'settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await videoStudy.restore();
  await appSettings.restore();
  runApp(EngfunApp(repository: MockLearningRepository()));
}

class EngfunApp extends StatelessWidget {
  const EngfunApp({super.key, required this.repository});
  final LearningRepository repository;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(valueListenable: appSettings.theme, builder: (context, mode, child) => MaterialApp(
    title: 'Engfun',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xff2563c9), useMaterial3: true),
    darkTheme: ThemeData(colorSchemeSeed: const Color(0xff2563c9), brightness: Brightness.dark, useMaterial3: true),
    themeMode: mode,
    home: Shell(repository: repository),
  ));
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
  static const features = ['视频精听', '每日时文', 'AI口语', '智能词汇', '语法课堂', '听力训练', '学习计划', '更多'];
  static const icons = [Icons.play_circle_outline, Icons.article_outlined, Icons.mic_none, Icons.menu_book, Icons.school_outlined, Icons.headphones, Icons.track_changes, Icons.grid_view_rounded];

  void openFeature(String name) => Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => name == '每日时文' ? const ReadingPage() : name == '视频精听' ? const VideoPage() : name == '智能词汇' ? const Scaffold(body: SafeArea(child: VocabularyPage())) : name == '听力训练' ? const ListeningPage() : name == 'AI口语' ? const SpeakingPage() : name == '语法课堂' ? const GrammarPage() : name == '学习计划' ? const StudyPlanPage() : Scaffold(appBar: AppBar(title: Text(name)), body: const Center(child: Text('功能建设中 · 暂未接入服务'))),
  ));

  static const featureColors = [Color(0xff7856df), Color(0xff2875dc), Color(0xff159e79), Color(0xffe99a26), Color(0xff2875dc), Color(0xff8960d9), Color(0xffdf6464), Color(0xff2875dc)];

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
            child: ClipRRect(borderRadius: BorderRadius.circular(14), child: CustomPaint(painter: _CoverPainter(c.category != '每日时文'), child: const SizedBox.expand()))),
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

  Widget home() => Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: ListView(
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
    children: [
      Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _MountainPainter())),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Good morning.', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text('每天进步一点点', style: Theme.of(context).textTheme.bodyLarge),
        ])),
      ]),
      const SizedBox(height: 18),
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xff183f80), Color(0xff477bb5)]), borderRadius: BorderRadius.circular(22)),
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: _LandscapePainter())),
          Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("DAILY ENGLISH", style: TextStyle(color: Colors.white70, letterSpacing: 1)),
            const SizedBox(height: 8),
            const Text('Today’s Reading', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Read · Learn · Think', style: TextStyle(color: Colors.white)),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => openFeature('每日时文'), style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xff183f80)), child: const Text('今日时文 →')),
          ])),
        ]),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, constraints) => GridView.count(
        crossAxisCount: constraints.maxWidth < 324 || MediaQuery.textScalerOf(context).scale(14) > 20 ? 2 : 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: MediaQuery.textScalerOf(context).scale(14) > 20 ? 1.0 : 1.12,
        children: List.generate(features.length, (i) => Material(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16), child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openFeature(features[i]),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icons[i], size: 30, color: featureColors[i]),
            const SizedBox(height: 8),
            Flexible(child: Text(features[i], textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge)),
          ])),
        ))),
      )),
      const SizedBox(height: 12),
      FutureBuilder<List<Course>>(
        future: courses,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('加载失败');
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.isEmpty) return const Text('暂无推荐');
          return Column(children: [
            section('今日推荐', '视频精听', snapshot.data!.toList()),
          ]);
        },
      ),
    ],
  )));

  Widget learningHub() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(colors: [Color(0xff183f80), Color(0xff477bb5)])),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('YOUR LEARNING SPACE', style: TextStyle(color: Colors.white70, letterSpacing: 1.2, fontSize: 12)),
          SizedBox(height: 10),
          Text('每天进步一点点', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('选择适合你的英语学习方式', style: TextStyle(color: Colors.white)),
        ]),
      ),
      const SizedBox(height: 24),
      Text('探索课程', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      for (var i = 0; i < 7; i++)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(borderRadius: BorderRadius.circular(20), onTap: () => openFeature(features[i]), child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(width: 54, height: 54, decoration: BoxDecoration(color: featureColors[i].withValues(alpha: .14), borderRadius: BorderRadius.circular(16)), child: Icon(icons[i], color: featureColors[i], size: 28)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(features[i], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(const ['跟随视频练习真实语境', '阅读双语文章，积累表达', '练习日常英语对话', '查词、测试与间隔复习', '理解规则并巩固知识', '训练听辨与理解能力', '安排每日学习任务'][i], style: Theme.of(context).textTheme.bodySmall),
              ])),
              const Icon(Icons.chevron_right),
            ]),
          )),
        )),
      TextButton(onPressed: () => openFeature('更多'), child: const Text('更多')),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: index == 2 || index == 3 ? null : AppBar(title: index == 0 ? const Row(children: [Icon(Icons.language, color: Color(0xff2563c9)), SizedBox(width: 8), Text('Engfun', style: TextStyle(fontWeight: FontWeight.bold))]) : Text(labels[index]), actions: index == 0 ? [IconButton(tooltip: '搜索', onPressed: () => openFeature('搜索'), icon: const Icon(Icons.search)), IconButton(tooltip: '消息', onPressed: () => openFeature('消息'), icon: const Icon(Icons.notifications_none))] : null),
    body: index == 0 ? home() : index == 1 ? learningHub() : index == 2 ? const SpeakingPage() : index == 3 ? const SafeArea(child: VocabularyPage()) : const ProfilePage(),
    bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (i) => setState(() => index = i), destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), label: '首页'),
      NavigationDestination(icon: Icon(Icons.auto_stories_outlined), label: '学习'),
      NavigationDestination(icon: Icon(Icons.mic_none), label: 'AI口语'),
      NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: '词汇'),
      NavigationDestination(icon: Icon(Icons.person_outline), label: '我的'),
    ]),
  );
}

class _MountainPainter extends CustomPainter {
  const _MountainPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x3373a8dc);
    final w = size.width, h = size.height;
    canvas.drawPath(Path()..moveTo(w*.42,h)..lineTo(w*.72,h*.12)..lineTo(w*.82,h*.55)..lineTo(w*.92,h*.02)..lineTo(w,h*.38)..lineTo(w,h)..close(),p);
    p.color = const Color(0x4484b9dc);
    canvas.drawPath(Path()..moveTo(w*.56,h)..lineTo(w*.83,h*.36)..lineTo(w*.91,h*.63)..lineTo(w,h*.28)..lineTo(w,h)..close(),p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LandscapePainter extends CustomPainter {
  const _LandscapePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w=size.width,h=size.height;
    final p=Paint();
    p.color=const Color(0xff6d94b9);
    canvas.drawCircle(Offset(w*.87,h*.24),h*.18,p);
    p.color=const Color(0xff244b70);
    canvas.drawPath(Path()..moveTo(w*.48,h)..lineTo(w*.72,h*.68)..lineTo(w*.83,h*.57)..lineTo(w,h*.72)..lineTo(w,h)..close(),p);
    p.color=const Color(0xffe1e8ec);
    canvas.drawPath(Path()..moveTo(w*.84,h*.62)..lineTo(w*.855,h*.24)..lineTo(w*.89,h*.24)..lineTo(w*.91,h*.62)..close(),p);
    p.color=const Color(0xffb65c4d);
    canvas.drawRect(Rect.fromLTWH(w*.85,h*.21,w*.045,h*.06),p);
    canvas.drawPath(Path()..moveTo(w*.84,h*.21)..lineTo(w*.873,h*.15)..lineTo(w*.905,h*.21)..close(),p);
    p.color=const Color(0xff183f80);
    canvas.drawRect(Rect.fromLTWH(w*.87,h*.38,w*.012,h*.08),p);
    p.shader=const LinearGradient(colors:[Color(0xff183f80),Color(0xdd183f80),Color(0x00183f80)],stops:[0,.52,1]).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size,p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter(this.space);
  final bool space;
  @override
  void paint(Canvas canvas, Size size) {
    final w=size.width,h=size.height;
    final p=Paint();
    if(space){
      p.color=const Color(0xffe2efff);
      for(var i=0;i<18;i++){canvas.drawCircle(Offset(w*((i*37)%97)/97,h*((i*23)%89)/89),.8,p);}
      p.color=const Color(0xff63a8d8);
      canvas.drawCircle(Offset(w*.68,h*.76),h*.48,p);
      p.color=const Color(0xffa3d7d5);
      canvas.drawOval(Rect.fromLTWH(w*.45,h*.51,w*.33,h*.17),p);
      p.color=Colors.white;
      canvas.drawPath(Path()..moveTo(w*.13,h*.38)..lineTo(w*.13,h*.64)..lineTo(w*.31,h*.51)..close(),p);
    }else{
      p.color=const Color(0xff8bd5e6);
      p.style=PaintingStyle.stroke;
      p.strokeWidth=1.5;
      for(var i=0;i<5;i++){final y=h*(.18+i*.15);canvas.drawLine(Offset(w*.08,y),Offset(w*.35,y),p);canvas.drawLine(Offset(w*.65,y),Offset(w*.92,y),p);}
      p.style=PaintingStyle.fill;
      p.color=const Color(0xffdcebf2);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w*.32,h*.22,w*.36,h*.55),const Radius.circular(8)),p);
      p.color=const Color(0xff164b73);
      canvas.drawCircle(Offset(w*.43,h*.43),h*.045,p);
      canvas.drawCircle(Offset(w*.57,h*.43),h*.045,p);
      canvas.drawRect(Rect.fromLTWH(w*.43,h*.59,w*.14,h*.035),p);
    }
  }
  @override
  bool shouldRepaint(covariant _CoverPainter oldDelegate) => oldDelegate.space != space;
}
