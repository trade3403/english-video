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

enum ReviewGrade { again, hard, good, easy }

class VocabularyReview {
  VocabularyReview({required this.dueAt, this.intervalDays = 0, this.ease = 2.5, this.repetitions = 0});
  DateTime dueAt;
  int intervalDays, repetitions;
  double ease;
  void apply(ReviewGrade grade, DateTime now) {
    switch (grade) {
      case ReviewGrade.again:
        repetitions = 0; intervalDays = 0; ease = (ease - 0.2).clamp(1.3, 3.0).toDouble(); dueAt = now.add(const Duration(minutes: 10));
      case ReviewGrade.hard:
        intervalDays = intervalDays < 1 ? 1 : (intervalDays * 1.2).ceil(); repetitions++; ease = (ease - 0.15).clamp(1.3, 3.0).toDouble(); dueAt = now.add(Duration(days: intervalDays));
      case ReviewGrade.good:
        intervalDays = intervalDays == 0 ? 1 : intervalDays == 1 ? 3 : (intervalDays * ease).round(); repetitions++; dueAt = now.add(Duration(days: intervalDays));
      case ReviewGrade.easy:
        intervalDays = intervalDays == 0 ? 2 : (intervalDays * (ease + 0.5)).round().clamp(2, 365); repetitions++; ease = (ease + 0.15).clamp(1.3, 3.0).toDouble(); dueAt = now.add(Duration(days: intervalDays));
    }
  }
}

class VideoStudyStore {
  VideoStudyStore({SharedPreferences? preferences}) : _preferences = preferences;
  SharedPreferences? _preferences;
  Future<void> _pending = Future.value();
  bool saveFailed = false;
  int quizAttempts = 0, quizCorrect = 0, listeningAttempts = 0, listeningCorrect = 0;
  final listeningWrongAnswers = <String, int>{};
  final reviews = <String, VocabularyReview>{};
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
      quizAttempts = data['quizAttempts'] is int ? data['quizAttempts'] as int : 0;
      quizCorrect = data['quizCorrect'] is int ? data['quizCorrect'] as int : 0;
      listeningAttempts = data['listeningAttempts'] is int ? data['listeningAttempts'] as int : 0;
      listeningCorrect = data['listeningCorrect'] is int ? data['listeningCorrect'] as int : 0;
      final wrong = data['listeningWrongAnswers'];
      if (wrong is Map) { for (final e in wrong.entries) { if (e.key is String && e.value is int) listeningWrongAnswers[e.key as String] = e.value as int; } }
      final savedReviews = data['reviews'];
      if (savedReviews is Map) { for (final e in savedReviews.entries) { if (e.key is String && e.value is Map) { final v = e.value as Map; final due = v['dueAt']; if (due is String) { final parsed = DateTime.tryParse(due); if (parsed != null) reviews[e.key as String] = VocabularyReview(dueAt: parsed, intervalDays: v['intervalDays'] is int ? v['intervalDays'] as int : 0, ease: v['ease'] is num ? (v['ease'] as num).toDouble() : 2.5, repetitions: v['repetitions'] is int ? v['repetitions'] as int : 0); } } } }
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
    final snapshot = jsonEncode({'favorites': favorites.toList(), 'history': history.map((key, value) => MapEntry(key, value.inMilliseconds)), 'meanings': meanings, 'reviews': reviews.map((key, value) => MapEntry(key, {'dueAt': value.dueAt.toIso8601String(), 'intervalDays': value.intervalDays, 'ease': value.ease, 'repetitions': value.repetitions})), 'quizAttempts': quizAttempts, 'quizCorrect': quizCorrect, 'listeningAttempts': listeningAttempts, 'listeningCorrect': listeningCorrect, 'listeningWrongAnswers': listeningWrongAnswers});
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
  void recordListeningAnswer(String lesson, String prompt, bool correct) {
    listeningAttempts++;
    if (correct) { listeningCorrect++; }
    else { listeningWrongAnswers['$lesson::$prompt'] = (listeningWrongAnswers['$lesson::$prompt'] ?? 0) + 1; }
    persist();
  }
  double get listeningAccuracy => listeningAttempts == 0 ? 0 : listeningCorrect / listeningAttempts;
  void recordQuizAnswer(String word, bool correct, {DateTime? now}) {
    quizAttempts++;
    if (correct) { quizCorrect++; gradeWord(word, ReviewGrade.good, now: now); }
    else { gradeWord(word, ReviewGrade.again, now: now); }
    persist();
  }
  double get quizAccuracy => quizAttempts == 0 ? 0 : quizCorrect / quizAttempts;
  void gradeWord(String word, ReviewGrade grade, {DateTime? now}) {
    final key = normalize(word);
    if (lookup(key) == null) return;
    final time = now ?? DateTime.now();
    final review = reviews.putIfAbsent(key, () => VocabularyReview(dueAt: time));
    review.apply(grade, time);
    persist();
  }
  List<String> dueWords({DateTime? now}) {
    final time = now ?? DateTime.now();
    return favorites.where((word) { final due = reviews[word]?.dueAt; return due == null || !due.isAfter(time); }).toList();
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
    const Text('听力统计'),
    Text('答题 ${store.listeningAttempts} 题 · 正确 ${store.listeningCorrect} 题 · 正确率 ${(store.listeningAccuracy * 100).toStringAsFixed(0)}%'),
    const Text('错题记录'),
    if (store.listeningWrongAnswers.isEmpty) const Text('暂无错题'),
    for (final entry in store.listeningWrongAnswers.entries) ListTile(title: Text(entry.key.split('::').last), subtitle: Text('错误次数：${entry.value}')),
    const Divider(),
    const Text('最近学习'),
    if (store.history.isEmpty) const Text('暂无学习记录'),
    for (final entry in store.history.entries) ListTile(title: Text(entry.key), subtitle: Text('上次位置：${entry.value.inSeconds}秒')),
  ]));
}
