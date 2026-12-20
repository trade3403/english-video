class Course {
  const Course(this.title, this.translation, this.category, this.level);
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
