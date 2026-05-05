/// Mirror of the backend's `MealRead` (GET/POST /api/v1/meals).
class MealRecord {
  final String id;
  final String userId;
  final DateTime consumedAt;
  final String mealType; // breakfast | lunch | snack | dinner
  final String dishName;
  final String confidence; // high | medium | low
  final int caloriesKcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String? notes;
  final DateTime createdAt;

  const MealRecord({
    required this.id,
    required this.userId,
    required this.consumedAt,
    required this.mealType,
    required this.dishName,
    required this.confidence,
    required this.caloriesKcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.notes,
    required this.createdAt,
  });

  factory MealRecord.fromJson(Map<String, dynamic> json) => MealRecord(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        consumedAt: DateTime.parse(json['consumed_at'] as String),
        mealType: json['meal_type'] as String,
        dishName: json['dish_name'] as String,
        confidence: json['confidence'] as String,
        caloriesKcal: (json['calories_kcal'] as num).toInt(),
        proteinG: (json['protein_g'] as num).toDouble(),
        carbsG: (json['carbs_g'] as num).toDouble(),
        fatG: (json['fat_g'] as num).toDouble(),
        notes: json['notes'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
