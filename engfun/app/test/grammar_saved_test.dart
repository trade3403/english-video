import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/grammar.dart';

void main() {
  test('grammar saved questions persist without duplicates', () async {
    SharedPreferences.setMockInitialValues({});
    await GrammarSavedStore.recordWrong('question');
    await GrammarSavedStore.recordWrong('question');
    expect(await GrammarSavedStore.read(GrammarSavedStore.wrongKey), ['question']);
    expect(await GrammarSavedStore.toggleFavorite('question'), isTrue);
    expect(await GrammarSavedStore.read(GrammarSavedStore.favoritesKey), ['question']);
    expect(await GrammarSavedStore.toggleFavorite('question'), isFalse);
    expect(await GrammarSavedStore.read(GrammarSavedStore.favoritesKey), isEmpty);
  });
}
