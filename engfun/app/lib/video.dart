import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'media_course_ui.dart';
import 'subtitles.dart';
import 'video_study.dart';
import 'sentence_repeat.dart';
export 'subtitles.dart' show demoSubtitles, SubtitleCue;

class VideoLesson {
  const VideoLesson(this.title, this.translation, this.category, this.level, this.duration);
  final String title, translation, category, level, duration;
}

const sampleVideos = [
  VideoLesson('Life Beyond Earth', '地球之外的生活', '科技', 'B2', '04:20'),
  VideoLesson('A Morning in London', '伦敦的早晨', '生活', 'A2', '03:15'),
  VideoLesson('The Power of Habits', '习惯的力量', '生活', 'B1', '05:10'),
];

class VideoPage extends StatefulWidget {
  const VideoPage({super.key});
  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  String category = '全部', level = '全部';
  @override
  Widget build(BuildContext context) {
    final items = sampleVideos.where((v) => (category == '全部' || v.category == category) && (level == '全部' || v.level == level)).toList();
    return Scaffold(appBar: AppBar(title: const Text('视频精听'), actions: [IconButton(tooltip: '学习记录', icon: const Icon(Icons.history), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => VideoStudyPage(store: videoStudy))))]), body: ListView(padding: const EdgeInsets.all(16), children: [
      const MediaCourseBanner(title: '跟着视频练英语', subtitle: '分级课程 · 双语字幕 · 逐句精听\n示例课程，使用独立测试视频', icon: Icons.play_circle_outline),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: ['全部', '科技', '生活'].map((v) => ChoiceChip(label: Text(v), selected: category == v, onSelected: (_) => setState(() => category = v))).toList()),
      Row(children: [
        const Text('难度：'),
        DropdownButton<String>(value: level, items: ['全部', 'A2', 'B1', 'B2'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => level = v!)),
      ]),
      const SizedBox(height: 12),
      Text('找到 ${items.length} 节课程', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      if (items.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('暂无匹配课程'))),
      for (final v in items) MediaCourseTile(
        title: v.title, translation: v.translation, metadata: '${v.category} · ${v.level} · ${v.duration}',
        icon: Icons.play_circle_outline,
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => VideoDetail(lesson: v))),
      ),
    ]));
  }
}

class VideoDetail extends StatefulWidget {
  const VideoDetail({super.key, required this.lesson});
  final VideoLesson lesson;
  @override
  State<VideoDetail> createState() => _VideoDetailState();
}

class _VideoDetailState extends State<VideoDetail> with WidgetsBindingObserver {
  VideoPlayerController? controller;
  bool loading = false, failed = false;
  double speed = 1;
  final repeat = SentenceRepeat();
  bool busy = false;
  int generation = 0;
  int gap = 0;
  List<SubtitleCue> available = const [];

  void cancelRepeat() { generation++; repeat.stop(); }

  Future<void> startSentence(int index) async {
    final p = controller;
    if (busy || p == null || !p.value.isInitialized || index < 0 || index >= available.length) return;
    final token = ++generation;
    setState(() { repeat.start(index); busy = true; });
    try {
      await p.pause();
      await p.seekTo(available[index].start);
      if (mounted && token == generation) await p.play();
    } finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> tick() async {
    final p = controller;
    if (!mounted || busy || !repeat.active || p == null || repeat.index >= available.length) return;
    final cue = available[repeat.index];
    final end = cue.end < p.value.duration ? cue.end : p.value.duration;
    if (p.value.position < end) return;
    final token = generation;
    setState(() => busy = true);
    try {
      await p.pause();
      if (!mounted || token != generation) return;
      final again = repeat.finish();
      if (again) {
        await Future<void>.delayed(Duration(seconds: gap));
        if (!mounted || token != generation) return;
        await p.seekTo(cue.start);
        if (mounted && token == generation) await p.play();
      }
    } finally { if (mounted) setState(() => busy = false); }
  }
  SubtitleMode subtitleMode = SubtitleMode.bilingual;
  static const demoUrl = 'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> load() async {
    if (loading) return;
    setState(() { loading = true; failed = false; });
    cancelRepeat();
    final old = controller;
    old?.removeListener(tick);
    controller = null;
    available = const [];
    await old?.dispose();
    if (!mounted) return;
    final next = VideoPlayerController.networkUrl(Uri.parse(demoUrl));
    controller = next;
    try {
      await next.initialize();
      if (!mounted || controller != next) return;
      await next.setPlaybackSpeed(speed);
      final saved = videoStudy.history[widget.lesson.title];
      if (saved != null && saved < next.value.duration) await next.seekTo(saved);
      if (!mounted || controller != next) return;
      next.addListener(tick);
      setState(() {
        available = demoSubtitles.where((c) => c.start < next.value.duration).toList(growable: false);
        loading = false;
      });
    } catch (_) {
      if (mounted && controller == next) setState(() { loading = false; failed = true; });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      cancelRepeat();
      final p = controller;
      if (p != null && p.value.isInitialized) videoStudy.record(widget.lesson.title, p.value.position);
      p?.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cancelRepeat();
    final p = controller;
    if (p != null && p.value.isInitialized) videoStudy.record(widget.lesson.title, p.value.position);
    controller?.removeListener(tick);
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final player = controller;
    return Scaffold(appBar: AppBar(title: const Text('视频课程')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Text(lesson.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(lesson.translation),
      Text('${lesson.level} · ${lesson.duration} · 示例课程', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 16),
      AspectRatio(aspectRatio: 16/9, child: Container(decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(16)), child: ClipRRect(borderRadius: BorderRadius.circular(16), child:
        loading ? const Center(child: CircularProgressIndicator()) :
        failed ? Center(child: TextButton(onPressed: load, child: const Text('加载失败，重试', style: TextStyle(color: Colors.white)))) :
        player != null && player.value.isInitialized ? Center(child: AspectRatio(aspectRatio: player.value.aspectRatio, child: VideoPlayer(player))) :
        Center(child: FilledButton.icon(onPressed: load, icon: const Icon(Icons.play_arrow), label: const Text('加载测试视频'))),
      ))),
      if (!loading && !failed && player != null && player.value.isInitialized)
        ValueListenableBuilder<VideoPlayerValue>(valueListenable: player, builder: (context, value, _) => Column(children: [
          if (value.hasError) TextButton(onPressed: load, child: const Text('播放失败，重试')),
          Slider(value: value.position.inMilliseconds.clamp(0, value.duration.inMilliseconds).toDouble(), max: value.duration.inMilliseconds > 0 ? value.duration.inMilliseconds.toDouble() : 1, onChanged: busy ? null : (v) { setState(cancelRepeat); player.seekTo(Duration(milliseconds: v.round())); }),
          Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            IconButton(tooltip: value.isPlaying ? '暂停' : '播放', icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow), onPressed: () { setState(cancelRepeat); if (value.isPlaying || busy) { player.pause(); } else { player.play(); } }),
            Text('${value.position.inSeconds}s / ${value.duration.inSeconds}s'),
            DropdownButton<double>(value: speed, items: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((v) => DropdownMenuItem(value: v, child: Text('${v}x'))).toList(), onChanged: (v) { if (v != null) { setState(() => speed = v); player.setPlaybackSpeed(v); } }),
          ]),
        ])),
      if (!loading && !failed && player != null && player.value.isInitialized && available.isNotEmpty)
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          Text('逐句精听 · 第${repeat.index + 1}句 / ${available.length}'),
          Wrap(spacing: 8, children: [
            IconButton(tooltip: '上一句', onPressed: busy || repeat.index == 0 ? null : () => startSentence(repeat.index - 1), icon: const Icon(Icons.skip_previous)),
            FilledButton(onPressed: busy ? null : () => startSentence(repeat.index), child: const Text('逐句播放')),
            IconButton(tooltip: '下一句', onPressed: busy || repeat.index + 1 >= available.length ? null : () => startSentence(repeat.index + 1), icon: const Icon(Icons.skip_next)),
            TextButton(onPressed: () { setState(cancelRepeat); player.pause(); }, child: const Text('停止精听')),
          ]),
          Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('循环次数'),
            DropdownButton<int>(value: repeat.limit, items: [1, 3, 5, 0].map((n) => DropdownMenuItem(value: n, child: Text(n == 0 ? '无限' : '$n次'))).toList(), onChanged: repeat.active || busy ? null : (n) => setState(() => repeat.limit = n!)),
            const Text('停顿'),
            DropdownButton<int>(value: gap, items: [0, 2, 5].map((n) => DropdownMenuItem(value: n, child: Text('$n秒'))).toList(), onChanged: repeat.active || busy ? null : (n) => setState(() => gap = n!)),
          ]),
        ]))),
      const SizedBox(height: 16),
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow, borderRadius: BorderRadius.circular(14),
      ), child: const Text('测试视频与课程内容无关，仅用于播放器验证。')),
      const Divider(),
      Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text('双语字幕 · 示例时间轴', style: Theme.of(context).textTheme.titleMedium),
        DropdownButton<SubtitleMode>(value: subtitleMode, items: SubtitleMode.values.map((m) => DropdownMenuItem(value: m, child: Text(m.label))).toList(), onChanged: (m) { if (m != null) setState(() => subtitleMode = m); }),
      ]),
      const Text('演示字幕与测试视频无关，正式课程字幕待接入。'),
      if (player != null && player.value.isInitialized && !loading && !failed)
        ValueListenableBuilder<VideoPlayerValue>(valueListenable: player, builder: (context, value, _) => SubtitlePanel(cues: demoSubtitles, position: value.position, mode: subtitleMode, onWord: (word) { setState(cancelRepeat); player.pause(); showWordLookup(context, word, videoStudy); }, onSeek: busy ? null : (position) { setState(cancelRepeat); player.seekTo(position > value.duration ? value.duration : position); }))
      else SubtitlePanel(cues: demoSubtitles, position: Duration.zero, mode: subtitleMode, onWord: (word) => showWordLookup(context, word, videoStudy)),
    ]));
  }
}
