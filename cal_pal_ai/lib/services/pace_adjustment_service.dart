import '../models/user_profile.dart';

/// Goal + pace adjustment in kcal/day — spec §1.3.
///
/// daily_target_kcal = TDEE + pace_adjustment
int paceAdjustment(Goal goal, Pace pace) {
  switch (goal) {
    case Goal.maintain:
      return 0;
    case Goal.lose:
      switch (pace) {
        case Pace.slowly:
          return -250;
        case Pace.steadily:
          return -500;
        case Pace.aggressively:
          return -750;
      }
    case Goal.gain:
      switch (pace) {
        case Pace.slowly:
          return 250;
        case Pace.steadily:
          return 300;
        case Pace.aggressively:
          return 500;
      }
  }
}
