import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/video_study.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('quiz answers persist accuracy and schedule wrong answers', () async {
    SharedPreferences.setMockInitialValues({});
    final store = VideoStudyStore();
    await store.restore();
    store.toggle('learn');
    store.recordQuizAnswer('learn', true, now: DateTime(2026, 12, 20));
    store.recordQuizAnswer('learn', false, now: DateTime(2026, 12, 20));
    await store.flush();
    expect(store.quizAttempts, 2);
    expect(store.quizCorrect, 1);
    expect(store.quizAccuracy, 0.5);
    expect(store.reviews['learn']?.dueAt, DateTime(2026, 12, 20, 0, 10));
    final restored = VideoStudyStore();
    await restored.restore();
    expect(restored.quizAttempts, 2);
    expect(restored.quizCorrect, 1);
  });
}
