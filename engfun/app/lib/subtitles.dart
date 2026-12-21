import 'package:flutter/material.dart';

enum SubtitleMode {
  bilingual('双语'), english('英文'), chinese('中文'), hidden('关闭');
  const SubtitleMode(this.label);
  final String label;
}

class SubtitleCue {
  const SubtitleCue(this.start, this.end, this.english, this.chinese);
  final Duration start, end;
  final String english, chinese;
  bool contains(Duration position) => position >= start && position < end;
}

const demoSubtitles = [
  SubtitleCue(Duration(seconds: 0), Duration(seconds: 4), "Hello, and welcome to today's lesson.", '你好，欢迎来到今天的课程。'),
  SubtitleCue(Duration(seconds: 4), Duration(seconds: 8), "Let's learn something new together.", '让我们一起学习新知识。'),
  SubtitleCue(Duration(seconds: 8), Duration(seconds: 12), 'Listen carefully and repeat the sentence.', '仔细听，并跟读这个句子。'),
];

const demoCues = demoSubtitles;

int activeCueIndex(List<SubtitleCue> cues, Duration position) => cues.indexWhere((cue) => cue.contains(position));

class SubtitlePanel extends StatelessWidget {
  const SubtitlePanel({super.key, required this.cues, required this.position, required this.mode, this.onSeek, this.onWord});
  final List<SubtitleCue> cues;
  final Duration position;
  final SubtitleMode mode;
  final ValueChanged<Duration>? onSeek;
  final ValueChanged<String>? onWord;

  @override
  Widget build(BuildContext context) {
    if (mode == SubtitleMode.hidden) return const SizedBox.shrink();
    final active = activeCueIndex(cues, position);
    return Column(children: [
      for (var i = 0; i < cues.length; i++)
        Card(
          key: ValueKey('cue-$i'),
          color: i == active ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
          elevation: 0,
          child: ListTile(
            selected: i == active,
            leading: Text('${cues[i].start.inSeconds}s'),
            title: mode == SubtitleMode.chinese || onWord == null ? Text(mode == SubtitleMode.chinese ? cues[i].chinese : cues[i].english) : Wrap(spacing: 4, children: [for (final word in cues[i].english.split(' ')) GestureDetector(onTap: () => onWord!(word.replaceAll(RegExp(r'[^a-zA-Z]'), '')), child: Text(word, style: const TextStyle(decoration: TextDecoration.underline)))]),
            subtitle: mode == SubtitleMode.bilingual ? Text(cues[i].chinese) : null,
            trailing: onSeek == null ? null : const Icon(Icons.play_arrow),
            onTap: onSeek == null ? null : () => onSeek!(cues[i].start),
          ),
        ),
    ]);
  }
}
