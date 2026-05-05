import '../models/user_profile.dart';
import 'bmr_service.dart';
import 'macro_split_service.dart';
import 'pace_adjustment_service.dart';
import 'safety_floor_service.dart';
import 'tdee_service.dart';
import 'weeks_to_goal_service.dart';

class CalorieResult {
  final double bmr;
  final double tdee;
  final double dailyTargetKcal;
  final int dailyAdjustmentKcal;
  final bool floorApplied;
  final int? weeksToGoal;
  final int proteinG;
  final int carbsG;
  final int fatG;
  final MacroPercentages percentages;

  const CalorieResult({
    required this.bmr,
    required this.tdee,
    required this.dailyTargetKcal,
    required this.dailyAdjustmentKcal,
    required this.floorApplied,
    required this.weeksToGoal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.percentages,
  });
}

/// Orchestrates Layer 1 + Layer 2 of the calc spec into a single result.
/// Each underlying formula lives in its own service so we can swap any of
/// them for a backend API call later without touching this orchestrator's
/// shape.
CalorieResult calculate(UserProfile profile, {DateTime? now}) {
  final age = profile.ageYearsAt(now ?? DateTime.now());
  final bmr = computeBmr(
    gender: profile.gender,
    weightKg: profile.weightKg,
    heightCm: profile.heightCm,
    ageYears: age,
  );
  final tdee = computeTdee(bmr, profile.activity);
  final adjustment = paceAdjustment(profile.goal, profile.pace);
  final floored = applySafetyFloor(tdee + adjustment, profile.gender);
  final weeks = computeWeeksToGoal(
    currentWeightKg: profile.weightKg,
    targetWeightKg: profile.targetWeightKg,
    dailyAdjustmentKcal: adjustment,
  );
  final macros = computeMacros(floored.kcal, profile.goal);

  return CalorieResult(
    bmr: bmr,
    tdee: tdee,
    dailyTargetKcal: floored.kcal,
    dailyAdjustmentKcal: adjustment,
    floorApplied: floored.floored,
    weeksToGoal: weeks,
    proteinG: macros.proteinG,
    carbsG: macros.carbsG,
    fatG: macros.fatG,
    percentages: percentagesFor(profile.goal),
  );
}
