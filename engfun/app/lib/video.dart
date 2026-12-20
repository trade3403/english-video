import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class SubtitleCue {
  const SubtitleCue(this.start, this.end, this.english, this.chinese);
  final Duration start, end;
  final String english, chinese;
}

const demoSubtitles = [
  SubtitleCue(Duration(seconds: 0), Duration(seconds: 4), 'Hello, and welcome to today’s lesson.', '你好，欢迎来到今天的课程。'),
  SubtitleCue(Duration(seconds: 4), Duration(seconds: 8), 'Let’s learn something new together.', '让我们一起学习新知识。'),
  SubtitleCue(Duration(seconds: 8), Duration(seconds: 12), 'Listen carefully and repeat the sentence.', '仔细听，并跟读这个句子。'),
];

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
    return Scaffold(appBar: AppBar(title: const Text('视频精听')), body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('示例课程 · 使用独立测试视频'),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: ['全部', '科技', '生活'].map((v) => ChoiceChip(label: Text(v), selected: category == v, onSelected: (_) => setState(() => category = v))).toList()),
      Row(children: [
        const Text('难度：'),
        DropdownButton<String>(value: level, items: ['全部', 'A2', 'B1', 'B2'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => level = v!)),
      ]),
      if (items.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('暂无匹配课程'))),
      for (final v in items) Card(child: ListTile(
        leading: const Icon(Icons.play_circle_outline, size: 36),
        title: Text(v.title), subtitle: Text('${v.translation}\n${v.category} · ${v.level} · ${v.duration}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => VideoDetail(lesson: v))),
      )),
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
  bool loading = false, failed = false, showChinese = true;
  double speed = 1;
  static const demoUrl = 'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> load() async {
    if (loading) return;
    setState(() { loading = true; failed = false; });
    final old = controller;
    controller = null;
    await old?.dispose();
    if (!mounted) return;
    final next = VideoPlayerController.networkUrl(Uri.parse(demoUrl));
    controller = next;
    try {
      await next.initialize();
      if (!mounted || controller != next) return;
      await next.setPlaybackSpeed(speed);
      if (!mounted || controller != next) return;
      setState(() => loading = false);
    } catch (_) {
      if (mounted && controller == next) setState(() { loading = false; failed = true; });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) controller?.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final player = controller;
    return Scaffold(appBar: AppBar(title: const Text('视频课程')), body: ListView(padding: const EdgeInsets.all(16), children: [
      AspectRatio(aspectRatio: 16/9, child: Container(decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(16)), child: ClipRRect(borderRadius: BorderRadius.circular(16), child:
        loading ? const Center(child: CircularProgressIndicator()) :
        failed ? Center(child: TextButton(onPressed: load, child: const Text('加载失败，重试', style: TextStyle(color: Colors.white)))) :
        player != null && player.value.isInitialized ? Center(child: AspectRatio(aspectRatio: player.value.aspectRatio, child: VideoPlayer(player))) :
        Center(child: FilledButton.icon(onPressed: load, icon: const Icon(Icons.play_arrow), label: const Text('加载测试视频'))),
      ))),
      if (!loading && !failed && player != null && player.value.isInitialized)
        ValueListenableBuilder<VideoPlayerValue>(valueListenable: player, builder: (context, value, _) => Column(children: [
          if (value.hasError) TextButton(onPressed: load, child: const Text('播放失败，重试')),
          Slider(value: value.position.inMilliseconds.clamp(0, value.duration.inMilliseconds).toDouble(), max: value.duration.inMilliseconds > 0 ? value.duration.inMilliseconds.toDouble() : 1, onChanged: (v) => player.seekTo(Duration(milliseconds: v.round()))),
          Row(children: [
            IconButton(tooltip: value.isPlaying ? '暂停' : '播放', icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow), onPressed: () => value.isPlaying ? player.pause() : player.play()),
            Text('${value.position.inSeconds}s / ${value.duration.inSeconds}s'),
            const Spacer(),
            DropdownButton<double>(value: speed, items: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((v) => DropdownMenuItem(value: v, child: Text('${v}x'))).toList(), onChanged: (v) { if (v != null) { setState(() => speed = v); player.setPlaybackSpeed(v); } }),
          ]),
        ])),
      const SizedBox(height: 16),
      Text(lesson.title, style: Theme.of(context).textTheme.headlineSmall),
      Text(lesson.translation),
      Text('${lesson.level} · ${lesson.duration} · 示例课程'),
      const Text('测试视频与课程内容无关，仅用于播放器验证。'),
      const Divider(),
      Row(children: [
        Expanded(child: Text('双语字幕', style: Theme.of(context).textTheme.titleLarge)),
        const Text('显示中文'),
        Switch(value: showChinese, onChanged: (v) => setState(() => showChinese = v)),
      ]),
      const Text('演示字幕时间轴 · 正式课程字幕待接入', style: TextStyle(fontSize: 12)),
      if (player == null || !player.value.isInitialized)
        const Padding(padding: EdgeInsets.all(12), child: Text('加载视频后可查看字幕时间轴。'))
      else
        ValueListenableBuilder<VideoPlayerValue>(valueListenable: player, builder: (context, value, _) {
          final active = demoSubtitles.indexWhere((s) => value.position >= s.start && value.position < s.end);
          return Column(children: [
            for (var i = 0; i < demoSubtitles.length; i++)
              Card(color: i == active ? Theme.of(context).colorScheme.primaryContainer : null, child: ListTile(
                dense: true,
                leading: Text(demoSubtitles[i].start.inSeconds.toString() + 's'),
                title: Text(demoSubtitles[i].english),
                subtitle: showChinese ? Text(demoSubtitles[i].chinese) : null,
                onTap: () => player.seekTo(demoSubtitles[i].start),
              )),
          ]);
        }),
    ]));
  }
}
