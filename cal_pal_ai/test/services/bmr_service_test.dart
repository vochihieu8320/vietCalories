import 'package:cal_pal_ai/models/user_profile.dart';
import 'package:cal_pal_ai/services/bmr_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('computeBmr — spec §1.1 Mifflin-St Jeor', () {
    test('male: Oliver (75.2 kg, 175 cm, 28 yrs) ≈ 1710.75', () {
      final bmr = computeBmr(
        gender: Gender.male,
        weightKg: 75.2,
        heightCm: 175,
        ageYears: 28,
      );
      expect(bmr, closeTo(1710.75, 0.01));
    });

    test('female: 60 kg, 165 cm, 30 yrs ≈ 1320.25', () {
      final bmr = computeBmr(
        gender: Gender.female,
        weightKg: 60,
        heightCm: 165,
        ageYears: 30,
      );
      // 600 + 1031.25 − 150 − 161 = 1320.25
      expect(bmr, closeTo(1320.25, 0.01));
    });

    test('other: average of male and female formulas', () {
      const weightKg = 70.0;
      const heightCm = 170.0;
      const ageYears = 35;
      final maleBmr = computeBmr(
        gender: Gender.male,
        weightKg: weightKg,
        heightCm: heightCm,
        ageYears: ageYears,
      );
      final femaleBmr = computeBmr(
        gender: Gender.female,
        weightKg: weightKg,
        heightCm: heightCm,
        ageYears: ageYears,
      );
      final otherBmr = computeBmr(
        gender: Gender.other,
        weightKg: weightKg,
        heightCm: heightCm,
        ageYears: ageYears,
      );
      expect(otherBmr, closeTo((maleBmr + femaleBmr) / 2, 0.01));
    });
  });

  group('UserProfile.ageYears — DOB→age derivation', () {
    test('birthday already passed this year', () {
      final dob = DateTime(2000, 1, 15);
      final now = DateTime(2026, 4, 28);
      final profile = UserProfile(
        gender: Gender.male,
        dob: dob,
        heightCm: 175,
        weightKg: 75,
        activity: ActivityLevel.moderate,
        goal: Goal.lose,
        pace: Pace.steadily,
        targetWeightKg: 70,
      );
      expect(profile.ageYearsAt(now), 26);
    });

    test('birthday not yet this year', () {
      final dob = DateTime(2000, 12, 1);
      final now = DateTime(2026, 4, 28);
      final profile = UserProfile(
        gender: Gender.male,
        dob: dob,
        heightCm: 175,
        weightKg: 75,
        activity: ActivityLevel.moderate,
        goal: Goal.lose,
        pace: Pace.steadily,
        targetWeightKg: 70,
      );
      expect(profile.ageYearsAt(now), 25);
    });

    test('birthday is today', () {
      final dob = DateTime(2000, 4, 28);
      final now = DateTime(2026, 4, 28);
      final profile = UserProfile(
        gender: Gender.male,
        dob: dob,
        heightCm: 175,
        weightKg: 75,
        activity: ActivityLevel.moderate,
        goal: Goal.lose,
        pace: Pace.steadily,
        targetWeightKg: 70,
      );
      expect(profile.ageYearsAt(now), 26);
    });
  });
}
