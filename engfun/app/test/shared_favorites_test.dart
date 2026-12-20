import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/video_study.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('reading and video words share persistent favorites', () async {
    SharedPreferences.setMockInitialValues({});
    final store = VideoStudyStore();
    await store.restore();
    store.addWord('responsibly', '负责任地');
    expect(store.toggle('responsibly'), isTrue);
    store.addWord('explore', '探索');
    expect(store.toggle('explore'), isTrue);
    await store.flush();
    final restored = VideoStudyStore();
    await restored.restore();
    expect(restored.favorites, containsAll(['responsibly', 'explore']));
    expect(restored.lookup('responsibly'), '负责任地');
    restored.toggle('responsibly');
    await restored.flush();
    expect(restored.favorites, isNot(contains('responsibly')));
  });
}
