import '../models/user_profile.dart';

class SafetyFloorResult {
  final double kcal;
  final bool floored;
  const SafetyFloorResult(this.kcal, this.floored);
}

/// Clamp the daily kcal target to a safe minimum — spec §1.4.
///
/// Female ≥ 1,200 kcal · Male/Other ≥ 1,500 kcal.
SafetyFloorResult applySafetyFloor(double rawKcal, Gender gender) {
  final floor = gender == Gender.female ? 1200.0 : 1500.0;
  if (rawKcal < floor) {
    return SafetyFloorResult(floor, true);
  }
  return SafetyFloorResult(rawKcal, false);
}
