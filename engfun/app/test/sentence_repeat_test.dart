import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/sentence_repeat.dart';

void main() {
  test('finite repeats stop at configured count', () {
    final r = SentenceRepeat()..limit = 3;
    r.start(1);
    expect(r.finish(), isTrue);
    expect(r.finish(), isTrue);
    expect(r.finish(), isFalse);
    expect(r.completed, 3);
    expect(r.index, 1);
  });
  test('unlimited repeat and cancellation', () {
    final r = SentenceRepeat()..limit = 0;
    r.start(0);
    for (var i = 0; i < 10; i++) { expect(r.finish(), isTrue); }
    r.stop();
    expect(r.finish(), isFalse);
    r.start(2);
    expect(r.completed, 0);
    expect(r.index, 2);
  });
}
