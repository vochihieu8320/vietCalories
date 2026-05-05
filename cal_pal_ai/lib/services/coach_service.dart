import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// One meal as serialized into the coach prompt context. Mirrors the
/// `recent_meals[]` items the backend expects.
class CoachMealContext {
  final String mealType;
  final String dishName;
  final int caloriesKcal;
  final double proteinG;
  final double carbsG;
  final double fatG;

  const CoachMealContext({
    required this.mealType,
    required this.dishName,
    required this.caloriesKcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  Map<String, dynamic> toJson() => {
        'meal_type': mealType,
        'dish_name': dishName,
        'calories_kcal': caloriesKcal,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
      };
}

/// Mirror of the backend's `CoachAnswer` (POST /api/v1/coach/ask).
class CoachAnswer {
  final String answer;
  final List<String> suggestions;

  const CoachAnswer({required this.answer, required this.suggestions});

  factory CoachAnswer.fromJson(Map<String, dynamic> json) => CoachAnswer(
        answer: (json['answer'] as String?) ?? '',
        suggestions: ((json['suggestions'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class CoachService {
  final Dio _dio;
  CoachService(this._dio);

  /// POST /api/v1/coach/ask — ask Cal Pal a free-form question with the user's
  /// current daily context attached. All target_* fields are optional; pass
  /// null when unknown and the backend renders an em-dash fallback.
  Future<CoachAnswer> ask({
    required String question,
    required int todayCalories,
    required double todayProteinG,
    required double todayCarbsG,
    required double todayFatG,
    required int todayWaterMl,
    int? targetCalories,
    int? targetProteinG,
    int? targetCarbsG,
    int? targetFatG,
    int? targetWaterMl,
    List<CoachMealContext> recentMeals = const [],
  }) async {
    final body = <String, dynamic>{
      'question': question,
      'today_calories': todayCalories,
      'today_protein_g': todayProteinG,
      'today_carbs_g': todayCarbsG,
      'today_fat_g': todayFatG,
      'today_water_ml': todayWaterMl,
      if (targetCalories != null) 'target_calories': targetCalories,
      if (targetProteinG != null) 'target_protein_g': targetProteinG,
      if (targetCarbsG != null) 'target_carbs_g': targetCarbsG,
      if (targetFatG != null) 'target_fat_g': targetFatG,
      if (targetWaterMl != null) 'target_water_ml': targetWaterMl,
      'recent_meals':
          recentMeals.take(10).map((m) => m.toJson()).toList(growable: false),
    };
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/coach/ask',
      data: body,
      options: Options(contentType: Headers.jsonContentType),
    );
    return CoachAnswer.fromJson(res.data!);
  }
}

final coachServiceProvider = Provider<CoachService>((ref) {
  return CoachService(ref.watch(apiClientProvider));
});
