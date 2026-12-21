import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engfun/profile.dart';

void main() {
  test('local profile defaults and persists edited fields', () async {
    SharedPreferences.setMockInitialValues({});
    expect((await LocalProfile.load()).name, '英语学习者');
    await const LocalProfile('Alex', 'B1').save();
    final profile = await LocalProfile.load();
    expect(profile.name, 'Alex');
    expect(profile.level, 'B1');
  });
}
