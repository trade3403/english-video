import 'api_client.dart';

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const ApiException('invalid_catalog');
  }
  return value;
}

String _field(Map<String, dynamic> value, String key) {
  final field = value[key];
  if (field is! String || field.isEmpty) {
    throw const ApiException('invalid_catalog');
  }
  return field;
}

List<T> _items<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  if (value is! List) throw const ApiException('invalid_catalog');
  return value.map((item) => parse(_object(item))).toList(growable: false);
}

class CatalogCategory {
  const CatalogCategory(this.id, this.slug, this.name);
  final String id, slug, name;
}

class CatalogCourse {
  const CatalogCourse(this.id, this.title, this.level);
  final String id, title, level;
  factory CatalogCourse.fromJson(Map<String, dynamic> value) =>
      CatalogCourse(_field(value, 'id'), _field(value, 'title'),
          _field(value, 'level'));
}

class CatalogLesson {
  const CatalogLesson(this.id, this.title, this.kind);
  final String id, title, kind;
}

class CatalogPage {
  const CatalogPage(this.items, this.nextCursor);
  final List<CatalogCourse> items;
  final String nextCursor;
}

class CourseDetail {
  const CourseDetail(this.course, this.lessons);
  final CatalogCourse course;
  final List<CatalogLesson> lessons;
}

class CatalogService {
  CatalogService(this.api);
  final ApiClient api;

  Future<List<CatalogCategory>> categories() async {
    final data = _object(await api.request('GET', ['categories']));
    return _items(data['items'], (v) => CatalogCategory(
        _field(v, 'id'), _field(v, 'slug'), _field(v, 'name')));
  }

  Future<CatalogPage> courses({String? category, String? cursor}) async {
    final data = _object(await api.request('GET', ['courses'], query: {
      if (category != null) 'category': category,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      'limit': '20',
    }));
    final next = data['next_cursor'];
    if (next is! String) throw const ApiException('invalid_catalog');
    return CatalogPage(_items(data['items'], CatalogCourse.fromJson), next);
  }

  Future<CourseDetail> detail(String id) async {
    final data = _object(await api.request('GET', ['courses', id]));
    final course = CatalogCourse.fromJson(_object(data['course']));
    if (course.id != id) throw const ApiException('invalid_catalog');
    return CourseDetail(course, _items(data['lessons'], (v) => CatalogLesson(
        _field(v, 'id'), _field(v, 'title'), _field(v, 'kind'))));
  }
}
