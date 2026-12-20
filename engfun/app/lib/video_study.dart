import 'package:flutter/material.dart';

const demoDictionary = <String, String>{
  'hello': '你好', 'welcome': '欢迎', 'lesson': '课程',
  'learn': '学习', 'something': '某事', 'new': '新的', 'together': '一起',
  'listen': '听', 'carefully': '仔细地', 'repeat': '重复', 'sentence': '句子',
};

class VideoStudyStore {
  final favorites = <String>{};
  final history = <String, Duration>{};
  String normalize(String word) => word.toLowerCase().trim();
  String? lookup(String word) => demoDictionary[normalize(word)];
  bool toggle(String word) {
    final key = normalize(word);
    if (lookup(key) == null) return false;
    if (favorites.remove(key)) return false;
    favorites.add(key);
    return true;
  }
  void record(String lesson, Duration position) {
    if (position >= Duration.zero) history[lesson] = position;
  }
}

final videoStudy = VideoStudyStore();

Future<void> showWordLookup(BuildContext context, String word, VideoStudyStore store) async {
  final key = store.normalize(word);
  final meaning = store.lookup(key);
  await showDialog<void>(context: context, builder: (context) => StatefulBuilder(builder: (context, update) => AlertDialog(
    title: Text(key),
    content: Text(meaning ?? '示例词典暂无释义'),
    actions: [
      if (meaning != null) TextButton(onPressed: () => update(() { store.toggle(key); }), child: Text(store.favorites.contains(key) ? '取消收藏' : '收藏单词')),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
    ],
  )));
}

class VideoStudyPage extends StatelessWidget {
  const VideoStudyPage({super.key, required this.store});
  final VideoStudyStore store;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('视频学习记录')), body: ListView(padding: const EdgeInsets.all(16), children: [
    const Text('本次运行记录 · 暂未持久化'),
    const SizedBox(height: 12),
    const Text('收藏单词'),
    if (store.favorites.isEmpty) const Text('暂无收藏'),
    for (final word in store.favorites) ListTile(title: Text(word), subtitle: Text(store.lookup(word) ?? '')),
    const Divider(),
    const Text('最近学习'),
    if (store.history.isEmpty) const Text('暂无学习记录'),
    for (final entry in store.history.entries) ListTile(title: Text(entry.key), subtitle: Text('上次位置：${entry.value.inSeconds}秒')),
  ]));
}
