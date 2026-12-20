import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/video_study.dart';

void main() {
  test('lookup and favorites normalize and deduplicate', () {
    final store = VideoStudyStore();
    expect(store.lookup(' Learn '), '学习');
    expect(store.toggle('Learn'), isTrue);
    expect(store.favorites, {'learn'});
    expect(store.toggle('learn'), isFalse);
    expect(store.favorites, isEmpty);
    expect(store.toggle('unknown'), isFalse);
  });
  test('history keeps latest position per lesson', () {
    final store = VideoStudyStore();
    store.record('A', const Duration(seconds: 3));
    store.record('A', const Duration(seconds: 7));
    store.record('B', Duration.zero);
    expect(store.history['A'], const Duration(seconds: 7));
    expect(store.history.length, 2);
  });
}
