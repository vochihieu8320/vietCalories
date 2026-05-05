import '../models/user_profile.dart';

class MacroSplit {
  final int proteinG;
  final int carbsG;
  final int fatG;
  const MacroSplit({
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });
}

/// Goal-specific protein/carbs/fat % split — spec §2.1.
class MacroPercentages {
  final double protein;
  final double carbs;
  final double fat;
  const MacroPercentages({
    required this.protein,
    required this.carbs,
    required this.fat,
  });
}

const _percentagesByGoal = <Goal, MacroPercentages>{
  Goal.lose: MacroPercentages(protein: 0.35, carbs: 0.40, fat: 0.25),
  Goal.maintain: MacroPercentages(protein: 0.30, carbs: 0.44, fat: 0.26),
  Goal.gain: MacroPercentages(protein: 0.35, carbs: 0.45, fat: 0.20),
};

MacroPercentages percentagesFor(Goal goal) => _percentagesByGoal[goal]!;

/// Convert daily kcal target → grams of protein/carbs/fat — spec §2.2.
///
/// Atwater constants: protein 4 kcal/g · carbs 4 kcal/g · fat 9 kcal/g.
MacroSplit computeMacros(double dailyKcal, Goal goal) {
  final p = percentagesFor(goal);
  return MacroSplit(
    proteinG: ((dailyKcal * p.protein) / 4).round(),
    carbsG: ((dailyKcal * p.carbs) / 4).round(),
    fatG: ((dailyKcal * p.fat) / 9).round(),
  );
}
