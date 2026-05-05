import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/meal_record.dart';
import 'analyze_service.dart' show detectMealType;
import 'api_client.dart';

class MealService {
  final Dio _dio;
  MealService(this._dio);

  /// POST /api/v1/meals — persist a new meal entry for the current user.
  Future<MealRecord> createMeal({
    required String mealType,
    required String dishName,
    required String confidence,
    required int caloriesKcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
    String? notes,
    DateTime? consumedAt,
  }) async {
    final body = <String, dynamic>{
      'meal_type': mealType,
      'dish_name': dishName,
      'confidence': confidence,
      'calories_kcal': caloriesKcal,
      'protein_g': proteinG,
      'carbs_g': carbsG,
      'fat_g': fatG,
      if (notes != null) 'notes': notes,
      if (consumedAt != null)
        'consumed_at': consumedAt.toUtc().toIso8601String(),
    };
    final res = await _dio.post<Map<String, dynamic>>('/api/v1/meals', data: body);
    return MealRecord.fromJson(res.data!);
  }

  /// PATCH /api/v1/meals/{id} — pass only the fields you want to change.
  Future<MealRecord> updateMeal(
    String id, {
    String? mealType,
    String? dishName,
    String? confidence,
    int? caloriesKcal,
    double? proteinG,
    double? carbsG,
    double? fatG,
    String? notes,
  }) async {
    final body = <String, dynamic>{};
    if (mealType != null) body['meal_type'] = mealType;
    if (dishName != null) body['dish_name'] = dishName;
    if (confidence != null) body['confidence'] = confidence;
    if (caloriesKcal != null) body['calories_kcal'] = caloriesKcal;
    if (proteinG != null) body['protein_g'] = proteinG;
    if (carbsG != null) body['carbs_g'] = carbsG;
    if (fatG != null) body['fat_g'] = fatG;
    if (notes != null) body['notes'] = notes;
    final res = await _dio.patch<Map<String, dynamic>>(
      '/api/v1/meals/$id',
      data: body,
    );
    return MealRecord.fromJson(res.data!);
  }

  /// Re-log [source] at the current time. Meal-type is recomputed from the
  /// current clock so that, e.g., logging breakfast phở at 7 PM records as
  /// dinner. All other fields are copied verbatim.
  Future<MealRecord> logAgain(MealRecord source) async {
    final now = DateTime.now();
    return createMeal(
      mealType: detectMealType(now),
      dishName: source.dishName,
      confidence: source.confidence,
      caloriesKcal: source.caloriesKcal,
      proteinG: source.proteinG,
      carbsG: source.carbsG,
      fatG: source.fatG,
      notes: source.notes,
      consumedAt: now,
    );
  }

  /// DELETE /api/v1/meals/{id} — returns once the server confirms (204).
  Future<void> deleteMeal(String id) async {
    await _dio.delete<void>('/api/v1/meals/$id');
  }

  /// GET /api/v1/meals — list meals for the current user, newest first.
  Future<List<MealRecord>> listMeals({
    DateTime? since,
    DateTime? until,
    int limit = 200,
  }) async {
    final res = await _dio.get<List<dynamic>>(
      '/api/v1/meals',
      queryParameters: {
        if (since != null) 'since': since.toUtc().toIso8601String(),
        if (until != null) 'until': until.toUtc().toIso8601String(),
        'limit': limit,
      },
    );
    return res.data!
        .map((e) => MealRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

final mealServiceProvider = Provider<MealService>((ref) {
  return MealService(ref.watch(apiClientProvider));
});

/// Today's meals, newest first. Refresh by `ref.invalidate(todayMealsProvider)`
/// after a new meal is logged.
final todayMealsProvider = FutureProvider<List<MealRecord>>((ref) async {
  final svc = ref.watch(mealServiceProvider);
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  return svc.listMeals(since: start);
});

/// Last N days of meals (default 7), newest first. Used by the diary screen.
final recentMealsProvider = FutureProvider.family<List<MealRecord>, int>(
  (ref, days) async {
    final svc = ref.watch(mealServiceProvider);
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: days - 1));
    return svc.listMeals(since: start, limit: 500);
  },
);
