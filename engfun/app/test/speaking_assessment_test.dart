import 'package:flutter_test/flutter_test.dart';
import 'package:engfun/speaking_assessment.dart';

void main() {
  test('assessment rewards longer complete speech', () {
    final short = assessSpeaking('Hello');
    final detailed = assessSpeaking('I went to the museum yesterday. I enjoyed the art and learned something new.');
    expect(detailed.wordCount, greaterThan(short.wordCount));
    expect(detailed.score, greaterThan(short.score));
  });
  test('assessment identifies filler words and gives feedback', () {
    final result = assessSpeaking('Um I like coffee uh');
    expect(result.feedback, isNotEmpty);
    expect(result.fluencyScore, lessThan(100));
  });
}
