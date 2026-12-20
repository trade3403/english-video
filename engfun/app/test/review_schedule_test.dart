import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/video_study.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('review grades schedule spaced intervals', () {
    final now = DateTime(2026, 12, 20);
    final review = VocabularyReview(dueAt: now);
    review.apply(ReviewGrade.good, now);
    expect(review.intervalDays, 1);
    review.apply(ReviewGrade.good, now);
    expect(review.intervalDays, 3);
    review.apply(ReviewGrade.easy, now);
    expect(review.intervalDays, greaterThan(3));
    review.apply(ReviewGrade.again, now);
    expect(review.intervalDays, 0);
    expect(review.dueAt, now.add(const Duration(minutes: 10)));
  });
  test('review plan persists and only favorites enter due queue', () async {
    SharedPreferences.setMockInitialValues({});
    final store = VideoStudyStore();
    await store.restore();
    store.toggle('learn');
    store.gradeWord('learn', ReviewGrade.good, now: DateTime(2026, 12, 20));
    await store.flush();
    final restored = VideoStudyStore();
    await restored.restore();
    expect(restored.reviews['learn']?.intervalDays, 1);
    expect(restored.dueWords(now: DateTime(2026, 12, 22)), ['learn']);
  });
}
