import 'api_client.dart';

class Course {
  const Course(this.title, this.translation, this.category, this.level, {this.id});
  final String? id;
  final String title, translation, category, level;
}

abstract interface class LearningRepository {
  Future<List<Course>> recommendations();
}

class MockLearningRepository implements LearningRepository {
  @override
  Future<List<Course>> recommendations() async => const [
    Course('How AI Changes Our Lives', '人工智能如何改变生活', '每日时文', 'B1'),
    Course('Life Beyond Earth', '地球之外的生活', '视频精听', 'B2'),
  ];
}

class RemoteLearningRepository implements LearningRepository {
  RemoteLearningRepository(this.api);
  final ApiClient api;

  @override
  Future<List<Course>> recommendations() async {
    final data = await api.request('GET', ['home']);
    if (data is! Map<String, dynamic> || data['recommendations'] is! List) {
      throw const ApiException('invalid_home');
    }
    return (data['recommendations'] as List).map((item) {
      if (item is! Map<String, dynamic> ||
          ['id', 'title', 'category_id', 'level'].any((k) => item[k] is! String)) {
        throw const ApiException('invalid_course');
      }
      return Course(item['title'] as String, '', item['category_id'] as String,
          item['level'] as String, id: item['id'] as String);
    }).toList(growable: false);
  }
}
