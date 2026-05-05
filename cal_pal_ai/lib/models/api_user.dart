/// Mirror of the backend's user row from GET/PATCH /api/v1/me.
class ApiUser {
  final String id;
  final String email;
  final String? displayName;
  final String? avatarUrl;
  final String? onboardingStep;
  final DateTime? onboardingCompletedAt;

  // Onboarding inputs (nullable for users created before profile capture).
  final String? gender;
  final DateTime? dob;
  final double? heightCm;
  final double? weightKg;
  final double? targetWeightKg;
  final String? activityLevel;
  final String? goal;
  final String? pace;

  // Resolved daily targets used by the home screen.
  final int? targetCaloriesKcal;
  final int? targetProteinG;
  final int? targetCarbsG;
  final int? targetFatG;
  final int? targetWaterMl;

  final DateTime createdAt;

  const ApiUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.avatarUrl,
    required this.onboardingStep,
    required this.onboardingCompletedAt,
    required this.gender,
    required this.dob,
    required this.heightCm,
    required this.weightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.goal,
    required this.pace,
    required this.targetCaloriesKcal,
    required this.targetProteinG,
    required this.targetCarbsG,
    required this.targetFatG,
    required this.targetWaterMl,
    required this.createdAt,
  });

  bool get hasFinishedOnboarding => onboardingCompletedAt != null;

  factory ApiUser.fromJson(Map<String, dynamic> json) => ApiUser(
        id: json['id'] as String,
        email: json['email'] as String,
        displayName: json['display_name'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        onboardingStep: json['onboarding_step'] as String?,
        onboardingCompletedAt: json['onboarding_completed_at'] == null
            ? null
            : DateTime.parse(json['onboarding_completed_at'] as String),
        gender: json['gender'] as String?,
        dob: json['dob'] == null
            ? null
            : DateTime.parse(json['dob'] as String),
        heightCm: (json['height_cm'] as num?)?.toDouble(),
        weightKg: (json['weight_kg'] as num?)?.toDouble(),
        targetWeightKg: (json['target_weight_kg'] as num?)?.toDouble(),
        activityLevel: json['activity_level'] as String?,
        goal: json['goal'] as String?,
        pace: json['pace'] as String?,
        targetCaloriesKcal: json['target_calories_kcal'] as int?,
        targetProteinG: json['target_protein_g'] as int?,
        targetCarbsG: json['target_carbs_g'] as int?,
        targetFatG: json['target_fat_g'] as int?,
        targetWaterMl: json['target_water_ml'] as int?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
