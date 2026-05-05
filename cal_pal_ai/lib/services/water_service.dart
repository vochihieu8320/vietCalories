import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/water_log.dart';
import 'api_client.dart';

class WaterService {
  final Dio _dio;
  WaterService(this._dio);

  /// POST /api/v1/water — record one drink.
  Future<WaterLog> logWater(int amountMl) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/water',
      data: {'amount_ml': amountMl},
    );
    return WaterLog.fromJson(res.data!);
  }

  /// GET /api/v1/water/today — total ml + count for today (UTC day).
  Future<WaterTotal> todayTotal() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/water/today');
    return WaterTotal.fromJson(res.data!);
  }
}

final waterServiceProvider = Provider<WaterService>((ref) {
  return WaterService(ref.watch(apiClientProvider));
});

/// Today's water total (refreshes via ref.invalidate).
final todayWaterProvider = FutureProvider<WaterTotal>((ref) async {
  return ref.watch(waterServiceProvider).todayTotal();
});
