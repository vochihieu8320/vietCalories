import 'package:cal_pal_ai/models/user_profile.dart';
import 'package:cal_pal_ai/services/tdee_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('computeTdee — spec §1.2', () {
    const bmr = 1700.0;

    test('sedentary × 1.20', () {
      expect(computeTdee(bmr, ActivityLevel.sedentary), closeTo(2040, 0.01));
    });

    test('light × 1.375', () {
      expect(computeTdee(bmr, ActivityLevel.light), closeTo(2337.5, 0.01));
    });

    test('moderate × 1.55', () {
      expect(computeTdee(bmr, ActivityLevel.moderate), closeTo(2635, 0.01));
    });

    test('very × 1.725', () {
      expect(computeTdee(bmr, ActivityLevel.very), closeTo(2932.5, 0.01));
    });

    test('extreme × 1.90', () {
      expect(computeTdee(bmr, ActivityLevel.extreme), closeTo(3230, 0.01));
    });

    test('multiplier exposed via enum getter', () {
      expect(ActivityLevel.sedentary.multiplier, 1.20);
      expect(ActivityLevel.extreme.multiplier, 1.90);
    });
  });
}
