import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/video_study.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('favorites and history survive store recreation', () async {
    SharedPreferences.setMockInitialValues({});
    final first = VideoStudyStore();
    await first.restore();
    first.toggle('learn');
    first.record('A', const Duration(milliseconds: 3500));
    await first.flush();
    final second = VideoStudyStore();
    await second.restore();
    expect(second.favorites, {'learn'});
    expect(second.history['A'], const Duration(milliseconds: 3500));
    second.toggle('learn');
    await second.flush();
    final third = VideoStudyStore();
    await third.restore();
    expect(third.favorites, isEmpty);
  });
  test('malformed storage is handled', () async {
    SharedPreferences.setMockInitialValues({VideoStudyStore.storageKey: 'invalid'});
    final store = VideoStudyStore();
    await store.restore();
    expect(store.saveFailed, isTrue);
    expect(store.favorites, isEmpty);
  });
}
