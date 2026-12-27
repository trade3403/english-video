import 'dart:math';
import 'api_client.dart';
import 'vocabulary_service.dart';

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const ApiException('invalid_review');
  }
  return value;
}

int _number(Map<String, dynamic> value, String key, {int min = 0}) {
  final n = value[key];
  if (n is! int || n < min || n > 4294967295) {
    throw const ApiException('invalid_review');
  }
  return n;
}

DateTime _date(Object? value) {
  final date = value is String ? DateTime.tryParse(value) : null;
  if (date == null || !date.isUtc) {
    throw const ApiException('invalid_review');
  }
  return date;
}

class DueReview {
  const DueReview(this.word, this.due, this.intervalDays, this.repetitions,
      this.version);
  final RemoteWord word;
  final DateTime due;
  final int intervalDays, repetitions, version;

  factory DueReview.fromJson(Object? value) {
    final v = _object(value);
    return DueReview(RemoteWord.fromJson(v['word']), _date(v['due_at']),
        _number(v, 'interval_days'), _number(v, 'repetitions'),
        _number(v, 'version', min: 1));
  }
}

class ReviewPage {
  const ReviewPage(this.items, this.nextCursor);
  final List<DueReview> items;
  final String nextCursor;
}

class ReviewSubmission {
  ReviewSubmission(this.card, this.grade, {String? requestId})
      : requestId = requestId ?? _newId() {
    if (grade < 0 || grade > 3 ||
        !RegExp(r'^[a-z0-9_-]{1,64}$').hasMatch(this.requestId)) {
      throw ArgumentError('Invalid review submission');
    }
  }
  final DueReview card;
  final int grade;
  final String requestId;

  static String _newId() {
    final random = Random.secure();
    return List.generate(16, (_) =>
        random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  Map<String, Object> toJson() => {
    'request_id': requestId, 'word_id': card.word.id,
    'grade': grade, 'version': card.version,
  };
}

class ReviewResult {
  const ReviewResult(this.nextDue, this.version);
  final DateTime nextDue;
  final int version;
}

class ReviewService {
  ReviewService(this.api);
  final ApiClient api;

  Future<ReviewPage> due({String? cursor}) async {
    final data = _object(await api.request('GET', ['reviews', 'due'], query: {
      'limit': '20',
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    }));
    final items = data['items'];
    final next = data['next_cursor'];
    if (items is! List || next is! String) {
      throw const ApiException('invalid_review');
    }
    return ReviewPage(items.map(DueReview.fromJson).toList(growable: false), next);
  }

  // Retry an uncertain submission with the same immutable request object.
  Future<ReviewResult> submit(ReviewSubmission submission) async {
    final data = _object(await api.request('POST', ['reviews', 'submit'],
        body: submission.toJson()));
    final version = _number(data, 'version', min: 1);
    if (version != submission.card.version + 1) {
      throw const ApiException('invalid_review');
    }
    return ReviewResult(_date(data['next_due']), version);
  }
}
