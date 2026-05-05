import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/api_user.dart';
import 'api_client.dart';

class ProfileService {
  final Dio _dio;
  ProfileService(this._dio);

  /// GET /api/v1/me — backend lazily upserts the row from the JWT on first call.
  Future<ApiUser> getMe() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/me');
    return ApiUser.fromJson(res.data!);
  }

  /// PATCH /api/v1/me — all fields optional, omit unset.
  Future<ApiUser> patchMe({
    String? displayName,
    String? avatarUrl,
    String? onboardingStep,
    DateTime? onboardingCompletedAt,
    String? gender,
    DateTime? dob,
    double? heightCm,
    double? weightKg,
    double? targetWeightKg,
    String? activityLevel,
    String? goal,
    String? pace,
    int? targetCaloriesKcal,
    int? targetProteinG,
    int? targetCarbsG,
    int? targetFatG,
    int? targetWaterMl,
  }) async {
    final body = <String, dynamic>{};
    if (displayName != null) body['display_name'] = displayName;
    if (avatarUrl != null) body['avatar_url'] = avatarUrl;
    if (onboardingStep != null) body['onboarding_step'] = onboardingStep;
    if (onboardingCompletedAt != null) {
      body['onboarding_completed_at'] = onboardingCompletedAt.toUtc().toIso8601String();
    }
    if (gender != null) body['gender'] = gender;
    if (dob != null) {
      final y = dob.year.toString().padLeft(4, '0');
      final m = dob.month.toString().padLeft(2, '0');
      final d = dob.day.toString().padLeft(2, '0');
      body['dob'] = '$y-$m-$d';
    }
    if (heightCm != null) body['height_cm'] = heightCm;
    if (weightKg != null) body['weight_kg'] = weightKg;
    if (targetWeightKg != null) body['target_weight_kg'] = targetWeightKg;
    if (activityLevel != null) body['activity_level'] = activityLevel;
    if (goal != null) body['goal'] = goal;
    if (pace != null) body['pace'] = pace;
    if (targetCaloriesKcal != null) {
      body['target_calories_kcal'] = targetCaloriesKcal;
    }
    if (targetProteinG != null) body['target_protein_g'] = targetProteinG;
    if (targetCarbsG != null) body['target_carbs_g'] = targetCarbsG;
    if (targetFatG != null) body['target_fat_g'] = targetFatG;
    if (targetWaterMl != null) body['target_water_ml'] = targetWaterMl;
    final res = await _dio.patch<Map<String, dynamic>>('/api/v1/me', data: body);
    return ApiUser.fromJson(res.data!);
  }

  /// Convenience: record that the user has reached step `step` in onboarding.
  Future<ApiUser> setOnboardingStep(String step) =>
      patchMe(onboardingStep: step);

  /// Convenience: mark onboarding as fully complete (sets completed_at = now).
  Future<ApiUser> completeOnboarding() =>
      patchMe(onboardingStep: 'complete', onboardingCompletedAt: DateTime.now());
}

final profileServiceProvider = Provider<ProfileService>((ref) {
  return ProfileService(ref.watch(apiClientProvider));
});

/// Current user's profile (refresh by `ref.invalidate(currentUserProvider)`).
final currentUserProvider = FutureProvider<ApiUser>((ref) async {
  return ref.watch(profileServiceProvider).getMe();
});

/// Reactive auth state — emits on sign-in, sign-out, token refresh.
/// Reads the current session synchronously on subscribe, then forwards
/// every Supabase auth-state-change event.
final authSessionProvider = StreamProvider<Session?>((ref) async* {
  final auth = Supabase.instance.client.auth;
  // ignore: avoid_print
  print('[AUTH] subscribed; initial session=${auth.currentSession?.user.email}');
  yield auth.currentSession;
  await for (final state in auth.onAuthStateChange) {
    // ignore: avoid_print
    print('[AUTH] event=${state.event}, session=${state.session?.user.email}');
    yield state.session;
  }
});
