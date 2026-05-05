/// Estimated weeks to reach the target weight — spec §1.5.
///
/// weeks = (|cur − target| × 7,700) / (|dailyAdj| × 7)
///
/// Returns null when no timeline can be computed (maintain goal,
/// zero adjustment, or current already equals target).
int? computeWeeksToGoal({
  required double currentWeightKg,
  required double targetWeightKg,
  required int dailyAdjustmentKcal,
}) {
  if (dailyAdjustmentKcal == 0) return null;
  final deltaKg = (currentWeightKg - targetWeightKg).abs();
  if (deltaKg == 0) return null;
  final weeks = (deltaKg * 7700) / (dailyAdjustmentKcal.abs() * 7);
  return weeks.round();
}
