import 'api_client.dart';

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const ApiException('invalid_vocabulary');
  }
  return value;
}

String _string(Map<String, dynamic> value, String key) {
  final field = value[key];
  if (field is! String) throw const ApiException('invalid_vocabulary');
  return field;
}

class RemoteWord {
  const RemoteWord(this.id, this.lemma, this.ipa, this.partOfSpeech,
      this.meaning, this.saved);
  final String id, lemma, ipa, partOfSpeech, meaning;
  final bool saved;

  factory RemoteWord.fromJson(Object? value) {
    final v = _object(value);
    final saved = v['saved'];
    if (saved is! bool) throw const ApiException('invalid_vocabulary');
    return RemoteWord(_string(v, 'id'), _string(v, 'lemma'),
        _string(v, 'ipa'), _string(v, 'part_of_speech'),
        _string(v, 'meaning'), saved);
  }
}

class WordExample {
  const WordExample(this.english, this.chinese);
  final String english, chinese;
}

class WordDetail {
  const WordDetail(this.word, this.examples);
  final RemoteWord word;
  final List<WordExample> examples;
}

class WordPage {
  const WordPage(this.items, this.nextCursor);
  final List<RemoteWord> items;
  final String nextCursor;
}

class VocabularyService {
  VocabularyService(this.api);
  final ApiClient api;

  Future<WordPage> search(String query, {String? cursor}) =>
      _page(['words'], query: query.trim(), cursor: cursor);

  Future<WordPage> favorites({String? cursor}) =>
      _page(['me', 'words'], cursor: cursor);

  Future<WordPage> _page(List<String> path, {String? query, String? cursor}) async {
    final data = _object(await api.request('GET', path, query: {
      'limit': '20',
      if (query != null) 'q': query,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    }));
    final items = data['items'];
    if (items is! List) throw const ApiException('invalid_vocabulary');
    return WordPage(items.map(RemoteWord.fromJson).toList(growable: false),
        _string(data, 'next_cursor'));
  }

  Future<WordDetail> detail(String id) async {
    final data = _object(await api.request('GET', ['words', id]));
    final word = RemoteWord.fromJson(data['word']);
    final examples = data['examples'];
    if (word.id != id || examples is! List) {
      throw const ApiException('invalid_vocabulary');
    }
    return WordDetail(word, examples.map((item) {
      final v = _object(item);
      return WordExample(_string(v, 'en_text'), _string(v, 'zh_text'));
    }).toList(growable: false));
  }

  Future<void> setSaved(String id, bool saved) async {
    await api.request(saved ? 'PUT' : 'DELETE', ['me', 'words', id]);
  }
}
