import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/study_plan.dart';

void main() {
  test('study plan persists goal and separates daily completion', () async {
    SharedPreferences.setMockInitialValues({});
    final day = DateTime(2026, 12, 21);
    expect((await StudyPlan.load(now: day)).minutes, 20);
    await const StudyPlan(35, {'每日时文'}).save(now: day);
    final saved = await StudyPlan.load(now: day);
    expect(saved.minutes, 35);
    expect(saved.completed, {'每日时文'});
    final tomorrow = await StudyPlan.load(now: day.add(const Duration(days: 1)));
    expect(tomorrow.minutes, 35);
    expect(tomorrow.completed, isEmpty);
  });
}
