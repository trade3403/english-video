import 'package:flutter/material.dart';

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
      const Text('示例课程 · 暂未接入视频源'),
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

class VideoDetail extends StatelessWidget {
  const VideoDetail({super.key, required this.lesson});
  final VideoLesson lesson;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('视频课程')), body: ListView(padding: const EdgeInsets.all(16), children: [
    AspectRatio(aspectRatio: 16/9, child: Container(decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(16)), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.play_circle_outline, color: Colors.white, size: 56),
      Text('播放器待接入', style: TextStyle(color: Colors.white)),
    ])))),
    const SizedBox(height: 16),
    Text(lesson.title, style: Theme.of(context).textTheme.headlineSmall),
    Text(lesson.translation),
    Text('${lesson.level} · ${lesson.duration} · 示例课程'),
    const Divider(),
    const Text('双语字幕与逐句精听将在后续阶段接入。'),
  ]));
}
