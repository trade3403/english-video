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
  DailyGoal? dailyGoal;

  @override
  Future<List<Course>> recommendations() async {
    dailyGoal = null;
    final data = await api.request('GET', ['home']);
    if (data is! Map<String, dynamic> || data['recommendations'] is! List) {
      throw const ApiException('invalid_home');
    }
    final courses = (data['recommendations'] as List).map((item) {
      if (item is! Map<String, dynamic> ||
          ['id', 'title', 'category_id', 'level'].any((k) => item[k] is! String)) {
        throw const ApiException('invalid_course');
      }
      return Course(item['title'] as String, '', item['category_id'] as String,
          item['level'] as String, id: item['id'] as String);
    }).toList(growable: false);
    if (data.containsKey('daily_goal')) {
      dailyGoal = DailyGoal.fromJson(data['daily_goal']);
    }
    return courses;
  }
}

class DailyGoal {
  const DailyGoal(this.date, this.timezone, this.targetMinutes,
      this.studiedSeconds, this.completedCount);
  final String date, timezone;
  final int? targetMinutes;
  final int studiedSeconds, completedCount;

  factory DailyGoal.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const ApiException('invalid_daily_goal');
    }
    final date = value['local_date'];
    final zone = value['timezone'];
    final target = value['target_minutes'];
    final seconds = value['studied_seconds'];
    final count = value['completed_count'];
    if (date is! String || zone is! String ||
        (target != null && (target is! int || target <= 0)) ||
        seconds is! int || seconds < 0 || count is! int || count < 0) {
      throw const ApiException('invalid_daily_goal');
    }
    return DailyGoal(date, zone, target as int?, seconds, count);
  }

  double? get progress => targetMinutes == null ? null :
      (studiedSeconds / (targetMinutes! * 60)).clamp(0.0, 1.0).toDouble();
}
