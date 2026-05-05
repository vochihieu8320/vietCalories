enum Gender { male, female, other }

enum ActivityLevel {
  sedentary(1.20),
  light(1.375),
  moderate(1.55),
  very(1.725),
  extreme(1.90);

  final double multiplier;
  const ActivityLevel(this.multiplier);
}

enum Goal { lose, maintain, gain }

enum Pace { slowly, steadily, aggressively }

class UserProfile {
  final Gender gender;
  final DateTime dob;
  final double heightCm;
  final double weightKg;
  final ActivityLevel activity;
  final Goal goal;
  final Pace pace;
  final double targetWeightKg;

  const UserProfile({
    required this.gender,
    required this.dob,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.goal,
    required this.pace,
    required this.targetWeightKg,
  });

  int ageYearsAt(DateTime now) {
    int age = now.year - dob.year;
    final hadBirthday = (now.month > dob.month) ||
        (now.month == dob.month && now.day >= dob.day);
    if (!hadBirthday) age -= 1;
    return age;
  }

  int get ageYears => ageYearsAt(DateTime.now());
}
