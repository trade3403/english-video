import 'package:engfun/data/api_client.dart';
import 'package:engfun/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('daily goal handles missing target and caps progress', () {
    final data = <String, dynamic>{
      'local_date': '2026-12-27', 'timezone': 'UTC',
      'target_minutes': null, 'studied_seconds': 1200, 'completed_count': 2,
    };
    expect(DailyGoal.fromJson(data).progress, isNull);
    data['target_minutes'] = 40;
    expect(DailyGoal.fromJson(data).progress, 0.5);
    data['target_minutes'] = 10;
    expect(DailyGoal.fromJson(data).progress, 1.0);
    data['target_minutes'] = 0;
    expect(() => DailyGoal.fromJson(data), throwsA(isA<ApiException>()));
  });

  test('home parses goal even when recommendations are empty', () async {
    final repo = RemoteLearningRepository(ApiClient(
      baseUrl: 'https://example.test', tokens: SessionTokens()..accessToken = 'a',
      transport: (_, __, ___, ____) async => const ApiResponse(200,
        '{"recommendations":[],"daily_goal":{"local_date":"2026-12-27","timezone":"UTC","target_minutes":20,"studied_seconds":600,"completed_count":1}}'),
    ));
    expect(await repo.recommendations(), isEmpty);
    expect(repo.dailyGoal!.progress, 0.5);
    expect(repo.dailyGoal!.completedCount, 1);
  });
}
