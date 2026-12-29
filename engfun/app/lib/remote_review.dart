import 'package:flutter/material.dart';

import 'data/api_client.dart';
import 'data/review_service.dart';

class RemoteReviewPage extends StatefulWidget {
  const RemoteReviewPage({super.key, required this.service});
  final ReviewService service;

  @override
  State<RemoteReviewPage> createState() => _RemoteReviewPageState();
}

class _RemoteReviewPageState extends State<RemoteReviewPage> {
  static const grades = ['忘记', '困难', '良好', '轻松'];
  List<DueReview> cards = [];
  String cursor = '';
  int completed = 0;
  bool revealed = false;
  bool busy = false;
  String? error;
  String? notice;
  ReviewSubmission? pending;

  @override
  void initState() {
    super.initState();
    run();
  }

  // A failed page fetch must never replay an already accepted grade.
  Future<void> run([int? grade]) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      if (grade != null) {
        pending = ReviewSubmission(cards.first, grade);
      }
    });
    try {
      final submission = pending;
      if (submission != null) {
        try {
          final result = await widget.service.submit(submission);
          if (!mounted) return;
          completed++;
          cards.removeAt(0);
          final local = result.nextDue.toLocal().toString().split('.').first;
          notice = '${submission.card.word.lemma} · 下次复习（本地时间）\n$local';
          pending = null;
          revealed = false;
          if (cards.isNotEmpty || cursor.isEmpty) return;
        } on ApiException catch (e) {
          if (e.status != 409) rethrow;
          if (!mounted) return;
          // All server conflicts invalidate the current submission.
          pending = null;
          cards.clear();
          cursor = '';
          revealed = false;
          notice = '复习状态冲突，已请求最新队列';
        }
      }
      final page = await widget.service.due(cursor: cursor);
      if (!mounted) return;
      cards = List.of(page.items);
      cursor = page.nextCursor;
    } on ApiException catch (e) {
      error = e.status == 401 || e.code == 'authentication_required'
          ? '请先登录后再复习'
          : pending == null ? '加载失败' : '提交失败';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = cards.firstOrNull?.word;
    return Scaffold(
      appBar: AppBar(title: const Text('智能复习')),
      body: SafeArea(child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('已复习 $completed 个 · 本批剩余 ${cards.length} 个'),
          if (notice != null)
            Padding(padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(notice!, style: TextStyle(color: theme.colorScheme.primary))),
          if (busy)
            const LinearProgressIndicator()
          else if (error != null) ...[
            Text(error!),
            FilledButton(onPressed: () => run(), child: const Text('重试')),
          ] else if (word == null) ...[
            const SizedBox(height: 40),
            const Icon(Icons.task_alt, size: 56),
            Text(completed == 0 ? '暂无到期单词' : '本轮复习完成',
                textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
            TextButton(onPressed: () => run(), child: const Text('刷新队列')),
          ] else ...[
            Card(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Text(word.lemma, style: theme.textTheme.headlineMedium),
                Text(word.ipa),
                const SizedBox(height: 24),
                if (revealed)
                  Text('${word.partOfSpeech} · ${word.meaning}',
                      style: theme.textTheme.titleLarge)
                else
                  FilledButton(onPressed: () => setState(() => revealed = true),
                      child: const Text('显示答案')),
              ]),
            )),
            if (revealed) ...[
              const Text('这次记得怎么样？'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < grades.length; i++)
                  FilledButton.tonal(onPressed: () => run(i), child: Text(grades[i])),
              ]),
            ],
          ],
        ],
      )),
    );
  }
}
