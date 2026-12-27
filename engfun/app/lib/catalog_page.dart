import 'package:flutter/material.dart';
import 'data/catalog_service.dart';

class RemoteCatalogPage extends StatefulWidget {
  const RemoteCatalogPage({super.key, required this.service});
  final CatalogService service;
  @override
  State<RemoteCatalogPage> createState() => _RemoteCatalogPageState();
}

class _RemoteCatalogPageState extends State<RemoteCatalogPage> {
  List<CatalogCategory> categories = [];
  List<CatalogCourse> courses = [];
  String? category;
  String cursor = '';
  bool busy = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    load(initial: true);
  }

  Future<void> load({bool initial = false, bool more = false}) async {
    setState(() { busy = true; failed = false; });
    try {
      final groups = initial ? await widget.service.categories() : categories;
      final page = await widget.service.courses(category: category,
          cursor: more ? cursor : null);
      if (!mounted) return;
      setState(() {
        categories = groups;
        courses = more ? [...courses, ...page.items] : page.items;
        cursor = page.nextCursor;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('服务器课程')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Wrap(spacing: 8, children: [
        ChoiceChip(label: const Text('全部'), selected: category == null,
            onSelected: busy ? null : (_) {
              setState(() { category = null; courses = []; cursor = ''; });
              load();
            }),
        for (final group in categories)
          ChoiceChip(label: Text(group.name), selected: category == group.slug,
              onSelected: busy ? null : (_) {
                setState(() { category = group.slug; courses = []; cursor = ''; });
                load();
              }),
      ]),
      if (busy) const LinearProgressIndicator(),
      if (failed) TextButton(onPressed: busy ? null : () => load(initial: categories.isEmpty),
          child: const Text('加载失败，重试')),
      if (!busy && !failed && courses.isEmpty) const Text('暂无课程'),
      for (final course in courses)
        ListTile(title: Text(course.title), subtitle: Text(course.level),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(
              builder: (_) => RemoteCoursePage(service: widget.service, id: course.id)))),
      if (cursor.isNotEmpty && !failed)
        TextButton(onPressed: busy ? null : () => load(more: true),
            child: const Text('加载更多')),
    ]),
  );
}

class RemoteCoursePage extends StatefulWidget {
  const RemoteCoursePage({super.key, required this.service, required this.id});
  final CatalogService service;
  final String id;
  @override
  State<RemoteCoursePage> createState() => _RemoteCoursePageState();
}

class _RemoteCoursePageState extends State<RemoteCoursePage> {
  late Future<CourseDetail> detail = widget.service.detail(widget.id);
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('课程详情')),
    body: FutureBuilder<CourseDetail>(future: detail, builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: TextButton(onPressed: () => setState(() {
          detail = widget.service.detail(widget.id);
        }), child: const Text('加载失败，重试')));
      }
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final value = snapshot.data!;
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text(value.course.title, style: Theme.of(context).textTheme.headlineSmall),
        Text(value.course.level),
        if (value.lessons.isEmpty) const Text('暂无课时'),
        for (final lesson in value.lessons)
          ListTile(title: Text(lesson.title), subtitle: Text('${lesson.kind} · 内容对接中')),
      ]);
    }),
  );
}
