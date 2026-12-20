import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const demoDictionary = <String, String>{
  'hello': '你好', 'welcome': '欢迎', 'lesson': '课程',
  'learn': '学习', 'something': '某事', 'new': '新的', 'together': '一起',
  'listen': '听', 'carefully': '仔细地', 'repeat': '重复', 'sentence': '句子',
  'responsibly': '负责任地', 'explore': '探索',
};

class VideoStudyStore {
  VideoStudyStore({SharedPreferences? preferences}) : _preferences = preferences;
  SharedPreferences? _preferences;
  Future<void> _pending = Future.value();
  bool saveFailed = false;
  final meanings = <String, String>{...demoDictionary};
  static const storageKey = 'engfun.video.study.v1';

  Future<void> restore() async {
    try {
      _preferences ??= await SharedPreferences.getInstance();
      meanings.addAll(demoDictionary);
    final raw = _preferences!.getString(storageKey);
      if (raw == null) return;
      final data = jsonDecode(raw);
      if (data is! Map) return;
      final words = data['favorites'];
      final positions = data['history'];
      final savedMeanings = data['meanings'];
      if (savedMeanings is Map) { for (final e in savedMeanings.entries) { if (e.key is String && e.value is String) meanings[e.key as String] = e.value as String; } }
      if (words is List) {
        favorites.addAll(words.whereType<String>().map(normalize).where((word) => lookup(word) != null));
      }
      if (positions is Map) {
        for (final entry in positions.entries) {
          if (entry.key is String && entry.value is int && (entry.value as int) >= 0) {
            history[entry.key as String] = Duration(milliseconds: entry.value as int);
          }
        }
      }
    } catch (_) { saveFailed = true; }
  }

  void persist() {
    final prefs = _preferences;
    if (prefs == null) return;
    final snapshot = jsonEncode({'favorites': favorites.toList(), 'history': history.map((key, value) => MapEntry(key, value.inMilliseconds)), 'meanings': meanings});
    _pending = _pending.then((_) async {
      try { saveFailed = !await prefs.setString(storageKey, snapshot); }
      catch (_) { saveFailed = true; }
    });
    unawaited(_pending);
  }

  Future<void> flush() => _pending;

  final favorites = <String>{};
  final history = <String, Duration>{};
  String normalize(String word) => word.toLowerCase().trim();
  String? lookup(String word) => meanings[normalize(word)];
  void addWord(String word, String meaning) {
    final key = normalize(word);
    if (key.isEmpty || meaning.trim().isEmpty) return;
    meanings[key] = meaning.trim();
    persist();
  }
  bool toggle(String word) {
    final key = normalize(word);
    if (lookup(key) == null) return false;
    if (favorites.remove(key)) { persist(); return false; }
    favorites.add(key);
    persist();
    return true;
  }
  void record(String lesson, Duration position) {
    if (position >= Duration.zero) { history[lesson] = position; persist(); }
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
    const Text('本地学习记录'),
    if (store.saveFailed) const Text('本地存储异常，部分记录可能未保存'),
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
