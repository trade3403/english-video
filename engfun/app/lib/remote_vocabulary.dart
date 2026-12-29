import 'remote_review.dart';
import 'data/review_service.dart';
import 'package:flutter/material.dart';
import 'data/vocabulary_service.dart';

class RemoteVocabularyPage extends StatefulWidget {
  const RemoteVocabularyPage({super.key, required this.service});
  final VocabularyService service;
  @override
  State<RemoteVocabularyPage> createState() => _RemoteVocabularyPageState();
}

class _RemoteVocabularyPageState extends State<RemoteVocabularyPage> {
  final query = TextEditingController();
  String activeQuery = '';
  bool savedOnly = false;
  bool busy = true;
  bool failed = false;
  String cursor = '';
  List<RemoteWord> words = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    setState(() { busy = true; failed = false; });
    try {
      final page = savedOnly
          ? await widget.service.favorites(cursor: more ? cursor : null)
          : await widget.service.search(activeQuery, cursor: more ? cursor : null);
      if (!mounted) return;
      setState(() {
        words = more ? [...words, ...page.items] : page.items;
        cursor = page.nextCursor;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void search() {
    if (busy) return;
    setState(() { activeQuery = query.text; words = []; cursor = ''; });
    load();
  }

  @override
  Widget build(BuildContext context) => SafeArea(child: ListView(
    padding: const EdgeInsets.all(16), children: [
      Text('智能词汇', style: Theme.of(context).textTheme.headlineSmall),
      const Text('服务器词库'),
      FilledButton.tonalIcon(
        icon: const Icon(Icons.style_outlined), label: const Text('智能复习'),
        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => RemoteReviewPage(service: ReviewService(widget.service.api)),
        )),
      ),
      Wrap(spacing: 8, children: [
        ChoiceChip(label: const Text('全部词汇'), selected: !savedOnly,
          onSelected: busy ? null : (_) {
            setState(() { savedOnly = false; words = []; cursor = ''; });
            load();
          }),
        ChoiceChip(label: const Text('我的收藏'), selected: savedOnly,
          onSelected: busy ? null : (_) {
            setState(() { savedOnly = true; words = []; cursor = ''; });
            load();
          }),
      ]),
      if (!savedOnly) ...[
        TextField(controller: query, enabled: !busy, maxLength: 100,
          onSubmitted: (_) => search(),
          decoration: const InputDecoration(labelText: '搜索单词')),
        FilledButton(onPressed: busy ? null : search, child: const Text('查询')),
      ],
      if (busy) const LinearProgressIndicator(),
      if (failed) TextButton(onPressed: busy ? null : () => load(),
          child: const Text('加载失败，请确认已登录后重试')),
      if (!busy && !failed && words.isEmpty) const Text('暂无词汇'),
      for (final word in words)
        ListTile(title: Text(word.lemma), subtitle: Text(word.meaning),
          trailing: Icon(word.saved ? Icons.bookmark : Icons.bookmark_border),
          onTap: busy ? null : () async {
            await Navigator.push(context, MaterialPageRoute<void>(
              builder: (_) => RemoteWordPage(service: widget.service, id: word.id)));
            if (mounted) await load();
          }),
      if (cursor.isNotEmpty && !failed)
        TextButton(onPressed: busy ? null : () => load(more: true),
            child: const Text('加载更多')),
    ],
  ));
}

class RemoteWordPage extends StatefulWidget {
  const RemoteWordPage({super.key, required this.service, required this.id});
  final VocabularyService service;
  final String id;
  @override
  State<RemoteWordPage> createState() => _RemoteWordPageState();
}

class _RemoteWordPageState extends State<RemoteWordPage> {
  late Future<WordDetail> detail = widget.service.detail(widget.id);
  bool saving = false;
  bool failed = false;

  Future<void> toggle(RemoteWord word) async {
    if (saving) return;
    setState(() { saving = true; failed = false; });
    try {
      await widget.service.setSaved(word.id, !word.saved);
      final updated = await widget.service.detail(word.id);
      if (mounted) setState(() => detail = Future.value(updated));
    } catch (_) {
      if (mounted) {
        setState(() {
          failed = true;
          detail = widget.service.detail(widget.id);
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('词汇详情')),
    body: FutureBuilder<WordDetail>(future: detail, builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: TextButton(onPressed: () => setState(() {
          detail = widget.service.detail(widget.id);
        }), child: const Text('读取失败，重试')));
      }
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final value = snapshot.data!;
      final word = value.word;
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text(word.lemma, style: Theme.of(context).textTheme.headlineMedium),
        Text(word.ipa),
        Text(word.partOfSpeech),
        Text(word.meaning),
        FilledButton(onPressed: saving ? null : () => toggle(word),
          child: Text(word.saved ? '取消收藏' : '添加收藏')),
        if (saving) const LinearProgressIndicator(),
        if (failed) const Text('收藏操作未确认，请重试'),
        for (final example in value.examples)
          ListTile(title: Text(example.english), subtitle: Text(example.chinese)),
      ]);
    }),
  );
}
