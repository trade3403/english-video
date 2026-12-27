import 'package:flutter/material.dart';
import 'data/repository.dart';
import 'data/catalog_service.dart';
import 'catalog_page.dart';
import 'data/api_client.dart';
import 'data/auth_service.dart';
import 'data/token_store.dart';
import 'account_page.dart';
import 'reading.dart';
import 'video.dart';
import 'vocabulary.dart';
import 'remote_vocabulary.dart';
import 'data/vocabulary_service.dart';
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
  const origin = String.fromEnvironment('ENGFUN_API_BASE_URL');
  final api = origin.isEmpty ? null : ApiClient.configured(tokens: SessionTokens());
  final auth = api == null ? null : AuthService(api, store: SecureTokenStore(api.base));
  if (auth != null) {
    try {
      await auth.restore();
    } catch (_) {
      // Fail closed: the account page requires a new login.
      auth.api.tokens.clear();
    }
  }
  runApp(EngfunApp(repository: api == null ? MockLearningRepository() : RemoteLearningRepository(api), auth: auth));
}

class EngfunApp extends StatelessWidget {
  const EngfunApp({super.key, required this.repository, this.auth});
  final LearningRepository repository;
  final AuthService? auth;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(valueListenable: appSettings.theme, builder: (context, mode, child) => MaterialApp(
    title: 'Engfun',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xff2563c9), useMaterial3: true),
    darkTheme: ThemeData(colorSchemeSeed: const Color(0xff2563c9), brightness: Brightness.dark, useMaterial3: true),
    themeMode: mode,
    home: Shell(repository: repository, auth: auth),
  ));
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.repository, this.auth});
  final LearningRepository repository;
  final AuthService? auth;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  late Future<List<Course>> courses = widget.repository.recommendations();
  static const labels = ['首页', '学习', 'AI口语', '词汇', '我的'];
  static const features = ['视频精听', '每日时文', 'AI口语', '智能词汇', '语法课堂', '听力训练', '学习计划', '更多'];
  static const icons = [Icons.play_circle_outline, Icons.article_outlined, Icons.mic_none, Icons.menu_book, Icons.school_outlined, Icons.headphones, Icons.track_changes, Icons.grid_view_rounded];

  Widget vocabularyPage() => widget.auth == null ? const SafeArea(child: VocabularyPage()) : RemoteVocabularyPage(service: VocabularyService(widget.auth!.api));

  void openFeature(String name) => Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => name == '每日时文' ? const ReadingPage() : name == '视频精听' ? const VideoPage() : name == '智能词汇' ? Scaffold(body: vocabularyPage()) : name == '听力训练' ? const ListeningPage() : name == 'AI口语' ? const SpeakingPage() : name == '语法课堂' ? const GrammarPage() : name == '学习计划' ? const StudyPlanPage() : Scaffold(appBar: AppBar(title: Text(name)), body: const Center(child: Text('功能建设中 · 暂未接入服务'))),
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
        onTap: c.id == null ? () => openFeature(c.category) : null,
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
          Container(width: 112, height: 82, decoration: BoxDecoration(
            gradient: LinearGradient(colors: c.category == '每日时文' ? [const Color(0xff123b62), const Color(0xff58a8c5)] : [const Color(0xff101d48), const Color(0xff586ba3)]),
            borderRadius: BorderRadius.circular(14)),
            child: ClipRRect(borderRadius: BorderRadius.circular(14), child: CustomPaint(painter: _CoverPainter(c.category != '每日时文'), child: const SizedBox.expand()))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            if (c.translation.isNotEmpty) Text(c.translation),
            const SizedBox(height: 5),
            Text(c.id == null ? '${c.level} · 示例资源' : '${c.level} · 服务器课程', style: Theme.of(context).textTheme.bodySmall),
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
          if (snapshot.hasError) {
            final error = snapshot.error;
            final signedOut = error is ApiException && error.code == 'authentication_required';
            return TextButton(onPressed: () {
              setState(() {
                if (signedOut) {
                  index = 4;
                } else {
                  courses = widget.repository.recommendations();
                }
              });
            }, child: Text(signedOut ? '登录后查看推荐' : '加载失败，重试'));
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final repository = widget.repository;
          final goal = repository is RemoteLearningRepository ? repository.dailyGoal : null;
          return Column(children: [
            if (goal != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('今日学习进度 · ${goal.date}'),
              Text('已学习 ${goal.studiedSeconds ~/ 60} 分钟 · 完成 ${goal.completedCount} 项'),
              Text(goal.targetMinutes == null ? '尚未设置每日目标' : '每日目标 ${goal.targetMinutes} 分钟'),
              if (goal.progress != null) LinearProgressIndicator(value: goal.progress),
            ]))),
            if (snapshot.data!.isEmpty) const Text('暂无推荐')
            else ...[
            if (widget.repository is RemoteLearningRepository)
              ...snapshot.data!.map((c) => ListTile(title: Text(c.title), subtitle: Text('${c.level} · 服务器课程'), onTap: widget.auth == null || c.id == null ? null : () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => RemoteCoursePage(service: CatalogService(widget.auth!.api), id: c.id!)))))
            else section('今日推荐', '视频精听', snapshot.data!.toList()),
            ],
          ]);
        },
      ),
    ],
  )));

  Widget learningHub() => Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 760),
    child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
      Text('每天进步一点点', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text('选择适合你的英语学习方式', style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 18),
      Material(color: const Color(0xff163e70), borderRadius: BorderRadius.circular(24), clipBehavior: Clip.antiAlias, child: InkWell(
        onTap: () => openFeature('学习计划'),
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: _MountainPainter())),
          Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('YOUR DAILY ROUTINE', style: TextStyle(color: Color(0xffc5d9ef), letterSpacing: 1.3, fontSize: 11)),
            const SizedBox(height: 12),
            const Text('今日学习计划', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('设定目标，按自己的节奏学习', style: TextStyle(color: Colors.white)),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: () => openFeature('学习计划'), style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xff163e70)), icon: const Icon(Icons.arrow_forward_rounded), label: const Text('学习计划')),
          ])),
        ]),
      )),
      const SizedBox(height: 24),
      if (widget.auth != null) OutlinedButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => RemoteCatalogPage(service: CatalogService(widget.auth!.api)))), child: const Text('浏览服务器课程')),
      Text('探索课程', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      const Text('六种学习方式，全面提升英语能力'),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, constraints) {
        final single = constraints.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(14) > 19;
        final width = single ? constraints.maxWidth : (constraints.maxWidth - 12) / 2;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (var i = 0; i < 6; i++) SizedBox(width: width, child: learningTile(i)),
        ]);
      }),
      const SizedBox(height: 12),
      TextButton(onPressed: () => openFeature('更多'), child: const Text('更多')),
    ]),
  ));

  Widget learningTile(int i) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = featureColors[i];
    final ink = dark ? Theme.of(context).colorScheme.onSurface : const Color(0xff172b43);
    const english = ['WATCH', 'READ', 'SPEAK', 'WORDS', 'GRAMMAR', 'LISTEN'];
    const descriptions = ['跟随视频练习真实语境', '阅读双语文章，积累表达', '练习日常英语对话', '查词、测试与间隔复习', '理解规则并巩固知识', '训练听辨与理解能力'];
    return Material(
      color: Color.alphaBlend(accent.withValues(alpha: dark ? .15 : .09), Theme.of(context).colorScheme.surface),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: () => openFeature(features[i]), child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(english[i], style: TextStyle(color: ink, fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700))),
            Icon(Icons.arrow_outward_rounded, color: ink, size: 16),
          ]),
          const SizedBox(height: 12),
          Center(child: SizedBox(height: 64, width: 90, child: Stack(alignment: Alignment.center, children: [
            Positioned(right: 4, top: 2, child: Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, color: accent.withValues(alpha: .16)))),
            Positioned(left: 8, bottom: 3, child: Container(width: 44, height: 44, decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: accent.withValues(alpha: .23)))),
            Icon(icons[i], size: 44, color: accent),
          ]))),
          const SizedBox(height: 12),
          Text(features[i], style: Theme.of(context).textTheme.titleMedium?.copyWith(color: ink, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(descriptions[i], style: Theme.of(context).textTheme.bodySmall?.copyWith(color: ink)),
        ]),
      )),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: index == 2 || index == 3 ? null : AppBar(title: index == 0 ? const Row(children: [Icon(Icons.language, color: Color(0xff2563c9)), SizedBox(width: 8), Flexible(child: Text('Engfun', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold)))]) : Text(labels[index]), actions: index == 0 ? [IconButton(tooltip: '搜索', onPressed: () => openFeature('搜索'), icon: const Icon(Icons.search)), IconButton(tooltip: '消息', onPressed: () => openFeature('消息'), icon: const Icon(Icons.notifications_none))] : null),
    body: index == 0 ? home() : index == 1 ? learningHub() : index == 2 ? const SpeakingPage() : index == 3 ? vocabularyPage() : widget.auth == null ? const ProfilePage() : AccountPage(auth: widget.auth!),
    bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (i) => setState(() { index = i; if (i == 0 && widget.repository is RemoteLearningRepository) courses = widget.repository.recommendations(); }), destinations: const [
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
