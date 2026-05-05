import 'package:cal_pal_ai/services/weeks_to_goal_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('computeWeeksToGoal — spec §1.5', () {
    test('75 → 68 kg at -500 kcal/day ≈ 15 weeks', () {
      // (7 × 7700) / (500 × 7) = 53900 / 3500 = 15.4 → rounds to 15
      final w = computeWeeksToGoal(
        currentWeightKg: 75,
        targetWeightKg: 68,
        dailyAdjustmentKcal: -500,
      );
      expect(w, 15);
    });

    test('symmetric on sign: gain +250 also produces a positive weeks count', () {
      // 3 kg gain at +250 kcal/day = (3 × 7700) / (250 × 7) = 13.2 → 13
      final w = computeWeeksToGoal(
        currentWeightKg: 70,
        targetWeightKg: 73,
        dailyAdjustmentKcal: 250,
      );
      expect(w, 13);
    });

    test('returns null when dailyAdjustment is 0 (maintain)', () {
      final w = computeWeeksToGoal(
        currentWeightKg: 75,
        targetWeightKg: 68,
        dailyAdjustmentKcal: 0,
      );
      expect(w, isNull);
    });

    test('returns null when current equals target', () {
      final w = computeWeeksToGoal(
        currentWeightKg: 70,
        targetWeightKg: 70,
        dailyAdjustmentKcal: -500,
      );
      expect(w, isNull);
    });
  });
}
