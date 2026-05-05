import '../models/user_profile.dart';

/// Mifflin-St Jeor BMR — spec §1.1.
///
/// Male:   BMR = 10·W + 6.25·H − 5·age + 5
/// Female: BMR = 10·W + 6.25·H − 5·age − 161
/// Other:  average of male and female formulas
double computeBmr({
  required Gender gender,
  required double weightKg,
  required double heightCm,
  required int ageYears,
}) {
  final base = (10 * weightKg) + (6.25 * heightCm) - (5 * ageYears);
  switch (gender) {
    case Gender.male:
      return base + 5;
    case Gender.female:
      return base - 161;
    case Gender.other:
      return base + ((5 - 161) / 2);
  }
}
