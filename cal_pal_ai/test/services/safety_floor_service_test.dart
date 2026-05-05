import 'package:cal_pal_ai/models/user_profile.dart';
import 'package:cal_pal_ai/services/safety_floor_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('applySafetyFloor — spec §1.4', () {
    test('female: clamps below 1200 to 1200 and flags floored', () {
      final r = applySafetyFloor(900, Gender.female);
      expect(r.kcal, 1200);
      expect(r.floored, isTrue);
    });

    test('female: passes through when at or above 1200', () {
      final r = applySafetyFloor(1500, Gender.female);
      expect(r.kcal, 1500);
      expect(r.floored, isFalse);
    });

    test('male: clamps below 1500 to 1500 and flags floored', () {
      final r = applySafetyFloor(1200, Gender.male);
      expect(r.kcal, 1500);
      expect(r.floored, isTrue);
    });

    test('male: passes through when at or above 1500', () {
      final r = applySafetyFloor(1800, Gender.male);
      expect(r.kcal, 1800);
      expect(r.floored, isFalse);
    });

    test('other: uses male/other floor of 1500', () {
      final r = applySafetyFloor(1300, Gender.other);
      expect(r.kcal, 1500);
      expect(r.floored, isTrue);
    });
  });
}
