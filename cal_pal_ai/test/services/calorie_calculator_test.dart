import 'package:cal_pal_ai/models/user_profile.dart';
import 'package:cal_pal_ai/services/calorie_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('calculate — end-to-end', () {
    test('Oliver: male / 28y / 175cm / 75.2kg / moderate / lose / steadily / 68kg', () {
      final profile = UserProfile(
        gender: Gender.male,
        dob: DateTime(1997, 8, 17),
        heightCm: 175,
        weightKg: 75.2,
        activity: ActivityLevel.moderate,
        goal: Goal.lose,
        pace: Pace.steadily,
        targetWeightKg: 68,
      );
      // Frozen "now" → age 28 (post-birthday).
      final r = calculate(profile, now: DateTime(2026, 4, 28));

      // BMR = 10·75.2 + 6.25·175 − 5·28 + 5 = 1710.75
      expect(r.bmr, closeTo(1710.75, 0.01));
      // TDEE = 1710.75 × 1.55 = 2651.6625
      expect(r.tdee, closeTo(2651.66, 0.01));
      // adjustment = lose × steadily = -500
      expect(r.dailyAdjustmentKcal, -500);
      // raw = 2151.66, above male floor (1500) → not floored
      expect(r.dailyTargetKcal, closeTo(2151.66, 0.01));
      expect(r.floorApplied, isFalse);
      // weeks = (7.2 × 7700) / (500 × 7) = 15.84 → 16
      expect(r.weeksToGoal, 16);
      // macros (lose 35/40/25):
      //   protein = 2151.66 × 0.35 / 4 = 188.27 → 188
      //   carbs   = 2151.66 × 0.40 / 4 = 215.17 → 215
      //   fat     = 2151.66 × 0.25 / 9 =  59.77 →  60
      expect(r.proteinG, 188);
      expect(r.carbsG, 215);
      expect(r.fatG, 60);
      expect(r.percentages.protein, 0.35);
    });

    test('safety floor kicks in for aggressive female deficit', () {
      final profile = UserProfile(
        gender: Gender.female,
        dob: DateTime(1995, 1, 1),
        heightCm: 155,
        weightKg: 50,
        activity: ActivityLevel.sedentary,
        goal: Goal.lose,
        pace: Pace.aggressively,
        targetWeightKg: 45,
      );
      final r = calculate(profile, now: DateTime(2026, 4, 28));
      // BMR = 500 + 968.75 − 155 − 161 = 1152.75
      // TDEE = 1152.75 × 1.20 = 1383.30
      // raw = 1383.30 − 750 = 633.30 → clamped to female floor (1200)
      expect(r.dailyTargetKcal, 1200);
      expect(r.floorApplied, isTrue);
    });

    test('maintain goal → no weeks-to-goal estimate', () {
      final profile = UserProfile(
        gender: Gender.male,
        dob: DateTime(1990, 6, 15),
        heightCm: 178,
        weightKg: 72,
        activity: ActivityLevel.light,
        goal: Goal.maintain,
        pace: Pace.steadily,
        targetWeightKg: 72,
      );
      final r = calculate(profile, now: DateTime(2026, 4, 28));
      expect(r.dailyAdjustmentKcal, 0);
      expect(r.weeksToGoal, isNull);
    });
  });
}
