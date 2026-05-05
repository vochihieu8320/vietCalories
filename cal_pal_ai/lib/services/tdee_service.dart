import '../models/user_profile.dart';

/// TDEE = BMR × activity multiplier — spec §1.2.
///
/// Multipliers come from the 5-option self-described activity scale:
/// sedentary 1.20 · light 1.375 · moderate 1.55 · very 1.725 · extreme 1.90.
double computeTdee(double bmr, ActivityLevel activity) {
  return bmr * activity.multiplier;
}
