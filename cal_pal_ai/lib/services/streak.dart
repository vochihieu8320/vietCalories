import '../models/meal_record.dart';

/// Number of consecutive days (counting back from today, or yesterday if today
/// has no meals yet) where the user logged at least one meal.
int computeStreakDays(List<MealRecord> meals) {
  if (meals.isEmpty) return 0;

  final days = meals
      .map((m) {
        final d = m.consumedAt.toLocal();
        return DateTime(d.year, d.month, d.day);
      })
      .toSet()
      .toList()
    ..sort((a, b) => b.compareTo(a)); // newest first

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));

  // Streak must include either today or yesterday — otherwise it's broken.
  if (days.first != today && days.first != yesterday) return 0;

  var streak = 1;
  for (var i = 1; i < days.length; i++) {
    final expected = days[i - 1].subtract(const Duration(days: 1));
    if (days[i] == expected) {
      streak++;
    } else {
      break;
    }
  }
  return streak;
}

/// Count meals logged today (local timezone).
int countMealsToday(List<MealRecord> meals) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return meals.where((m) {
    final d = m.consumedAt.toLocal();
    return DateTime(d.year, d.month, d.day) == today;
  }).length;
}

/// Pick an encouragement message based on the streak length.
String streakMessage(int streak, int mealsToday) {
  if (streak == 0) return "Let's get started — log your first meal!";
  if (mealsToday == 1 && streak == 1) {
    return "First meal logged! Come back tomorrow to start a streak.";
  }
  if (streak == 1) return "Nice — keep going tomorrow to build a streak!";
  if (streak < 3) return "$streak days in a row — you're warming up 🔥";
  if (streak < 7) return "$streak day streak — building the habit!";
  if (streak < 14) return "$streak days strong — momentum unlocked!";
  if (streak < 30) return "$streak days — that's discipline 💪";
  return "$streak days — absolutely legendary 🏆";
}
