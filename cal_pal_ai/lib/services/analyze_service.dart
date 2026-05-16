import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/analyze_result.dart';
import 'api_client.dart';

/// Auto-detects the meal type for a photo taken at [now].
/// 5–10  → breakfast,  11–14 → lunch,  14–17 → snack,
/// 17–21 → dinner,     else  → snack (late).
String detectMealType(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 11) return 'breakfast';
  if (h >= 11 && h < 14) return 'lunch';
  if (h >= 14 && h < 17) return 'snack';
  if (h >= 17 && h < 21) return 'dinner';
  return 'snack';
}

class AnalyzeService {
  final Dio _dio;
  AnalyzeService(this._dio);

  /// POST /api/v1/analyze with the image as multipart.
  ///
  /// On a failed first detection, the confirm screen surfaces a hints form;
  /// any non-empty hint is forwarded here so the backend can re-prompt with
  /// the user's context. Backend ignores unknown fields, so this is
  /// safe to call even if the API hasn't shipped support yet.
  Future<AnalyzeResult> analyzePhoto(
    File image, {
    String? dishNameHint,
    String? cuisineHint,
    String? userNote,
  }) async {
    final form = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        image.path,
        filename: image.uri.pathSegments.last,
      ),
      if (dishNameHint != null && dishNameHint.trim().isNotEmpty)
        'dish_name_hint': dishNameHint.trim(),
      if (cuisineHint != null && cuisineHint.trim().isNotEmpty)
        'cuisine_hint': cuisineHint.trim(),
      if (userNote != null && userNote.trim().isNotEmpty)
        'user_note': userNote.trim(),
    });
    // Vision is slow — bump timeouts just for this call.
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/analyze',
      data: form,
      options: Options(
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
    return AnalyzeResult.fromJson(res.data!);
  }
}

final analyzeServiceProvider = Provider<AnalyzeService>((ref) {
  return AnalyzeService(ref.watch(apiClientProvider));
});
