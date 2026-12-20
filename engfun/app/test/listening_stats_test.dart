import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/video_study.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('listening scores and wrong answers persist', () async {
    SharedPreferences.setMockInitialValues({});
    final store = VideoStudyStore();
    await store.restore();
    store.recordListeningAnswer('Coffee', 'What drink?', true);
    store.recordListeningAnswer('Coffee', 'Where?', false);
    store.recordListeningAnswer('Coffee', 'Where?', false);
    await store.flush();
    expect(store.listeningAttempts, 3);
    expect(store.listeningCorrect, 1);
    expect(store.listeningAccuracy, closeTo(1 / 3, 0.0001));
    expect(store.listeningWrongAnswers['Coffee::Where?'], 2);
    final restored = VideoStudyStore();
    await restored.restore();
    expect(restored.listeningAttempts, 3);
    expect(restored.listeningWrongAnswers['Coffee::Where?'], 2);
  });
}
