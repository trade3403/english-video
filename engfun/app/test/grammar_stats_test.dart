import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/grammar.dart';

void main() {
  test('grammar stats persist concurrent answer counts and accuracy', () async {
    SharedPreferences.setMockInitialValues({});
    expect((await GrammarStats.load()).accuracy, 0);
    await Future.wait([GrammarStats.record(true), GrammarStats.record(false), GrammarStats.record(true)]);
    final stats = await GrammarStats.load();
    expect(stats.total, 3);
    expect(stats.correct, 2);
    expect(stats.accuracy, 67);
  });
}
