howimport 'package:cal_pal_ai/models/user_profile.dart';
import 'package:cal_pal_ai/services/macro_split_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('computeMacros — spec §2.2 worked example', () {
    test('lose / 1500 kcal → 131p · 150c · 42f', () {
      final m = computeMacros(1500, Goal.lose);
      expect(m.proteinG, 131); // 1500 × 0.35 / 4 = 131.25 → 131
      expect(m.carbsG, 150); //  1500 × 0.40 / 4 = 150
      expect(m.fatG, 42); //     1500 × 0.25 / 9 = 41.67 → 42
    });

    test('maintain / 2000 kcal → 150p · 220c · 58f', () {
      final m = computeMacros(2000, Goal.maintain);
      expect(m.proteinG, 150); // 2000 × 0.30 / 4 = 150
      expect(m.carbsG, 220); //   2000 × 0.44 / 4 = 220
      expect(m.fatG, 58); //      2000 × 0.26 / 9 = 57.78 → 58
    });

    test('gain / 2500 kcal → 219p · 281c · 56f', () {
      final m = computeMacros(2500, Goal.gain);
      expect(m.proteinG, 219); // 2500 × 0.35 / 4 = 218.75 → 219
      expect(m.carbsG, 281); //   2500 × 0.45 / 4 = 281.25 → 281
      expect(m.fatG, 56); //      2500 × 0.20 / 9 = 55.56 → 56
    });
  });

  group('percentagesFor — spec §2.1', () {
    test('lose: 35/40/25', () {
      final p = percentagesFor(Goal.lose);
      expect(p.protein, 0.35);
      expect(p.carbs, 0.40);
      expect(p.fat, 0.25);
    });
    test('maintain: 30/44/26', () {
      final p = percentagesFor(Goal.maintain);
      expect(p.protein, 0.30);
      expect(p.carbs, 0.44);
      expect(p.fat, 0.26);
    });
    test('gain: 35/45/20', () {
      final p = percentagesFor(Goal.gain);
      expect(p.protein, 0.35);
      expect(p.carbs, 0.45);
      expect(p.fat, 0.20);
    });
  });
}
